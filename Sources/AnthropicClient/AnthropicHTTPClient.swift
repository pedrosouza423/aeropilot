import AgentCore
import Foundation

/// Política de retry da spec 03: até 3 novas tentativas; backoff 1 s, 2 s, 4 s (+ jitter); `retry-after` respeitado no 429.
public struct RetryPolicy: Sendable {
    public var maxRetries: Int
    public var baseDelay: Double
    public var maxRetryAfter: Double
    /// Jitter somado ao atraso (recebe o atraso base).
    public var jitter: @Sendable (Double) -> Double

    public init(maxRetries: Int = 3, baseDelay: Double = 1, maxRetryAfter: Double = 60,
                jitter: @escaping @Sendable (Double) -> Double = { Double.random(in: 0...($0 * 0.25)) }) {
        self.maxRetries = maxRetries
        self.baseDelay = baseDelay
        self.maxRetryAfter = maxRetryAfter
        self.jitter = jitter
    }

    public static let standard = RetryPolicy()
}

public struct AnthropicHTTPClient: Sendable {
    /// Versão única da API (spec 03). A doc viva usa 2026-10-21 (F0.3); validar no teste live.
    public static let apiVersion = "2026-10-21"
    public static let defaultEndpoint = URL(string: "https://api.anthropic.com/v1/messages")
        ?? URL(fileURLWithPath: "/")
    public static let requestTimeout: TimeInterval = 120

    private let session: URLSession
    private let endpoint: URL
    private let betas: [String]
    private let retry: RetryPolicy
    private let sleep: @Sendable (Double) async throws -> Void

    public init(session: URLSession = .shared, endpoint: URL = AnthropicHTTPClient.defaultEndpoint,
                betas: [String] = [], retry: RetryPolicy = .standard,
                sleep: @escaping @Sendable (Double) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }) {
        self.session = session
        self.endpoint = endpoint
        self.betas = betas
        self.retry = retry
        self.sleep = sleep
    }

    public func send(_ request: MessagesRequest, apiKey: String) async throws -> MessagesResponse {
        let body: Data
        do { body = try WireCoding.makeEncoder().encode(request) } catch {
            throw AnthropicError.invalidRequest("não foi possível codificar a requisição")
        }
        var urlRequest = URLRequest(url: endpoint, timeoutInterval: Self.requestTimeout)
        urlRequest.httpMethod = "POST"
        urlRequest.httpBody = body
        urlRequest.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        urlRequest.setValue(Self.apiVersion, forHTTPHeaderField: "anthropic-version")
        urlRequest.setValue("application/json", forHTTPHeaderField: "content-type")
        if !betas.isEmpty { urlRequest.setValue(betas.joined(separator: ","), forHTTPHeaderField: "anthropic-beta") }

        var retries = 0
        while true {
            try Task.checkCancellation()
            let failure: (error: AnthropicError, wait: Double?)
            do {
                let (data, response) = try await session.data(for: urlRequest)
                guard let http = response as? HTTPURLResponse else {
                    throw AnthropicError.network("resposta sem HTTP")
                }
                if (200..<300).contains(http.statusCode) {
                    do { return try WireCoding.makeDecoder().decode(MessagesResponse.self, from: data) } catch {
                        throw AnthropicError.decoding("JSON inesperado")
                    }
                }
                failure = try classify(status: http.statusCode, retryAfter: http.value(forHTTPHeaderField: "retry-after"), data: data)
            } catch is CancellationError {
                throw CancellationError()
            } catch let e as URLError where e.code == .cancelled {
                throw CancellationError()
            } catch let e as URLError {
                failure = (.network(Self.describe(e)), nil)
            } catch let e as AnthropicError {
                throw e
            }
            // Só chega aqui para falhas repetíveis.
            guard retries < retry.maxRetries else { throw failure.error }
            let base = retry.baseDelay * pow(2, Double(retries))
            let delay = failure.wait.map { min($0, retry.maxRetryAfter) } ?? (base + retry.jitter(base))
            retries += 1
            try await sleep(delay)
        }
    }

    /// Lança erro definitivo; devolve a falha (e a espera sugerida) quando vale tentar de novo.
    private func classify(status: Int, retryAfter: String?, data: Data) throws -> (error: AnthropicError, wait: Double?) {
        switch status {
        case 429: return (.rateLimited, retryAfter.flatMap { Double($0) }.map { max($0, 0) })
        case 529: return (.overloaded, nil)
        case 500, 502, 503: return (.server(status), nil)
        case 401, 403: throw AnthropicError.auth
        case 413: throw AnthropicError.payloadTooLarge
        case 400..<500:
            let message = (try? WireCoding.makeDecoder().decode(APIErrorBody.self, from: data))?.message ?? "HTTP \(status)"
            throw AnthropicError.invalidRequest(message)
        default: throw AnthropicError.server(status)
        }
    }

    private static func describe(_ e: URLError) -> String {
        switch e.code {
        case .timedOut: return "tempo esgotado"
        case .notConnectedToInternet: return "sem conexão com a internet"
        case .networkConnectionLost: return "conexão perdida"
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed: return "não foi possível conectar ao servidor"
        default: return "erro \(e.code.rawValue)"
        }
    }
}
