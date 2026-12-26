import AgentCore
import Foundation
import Testing
@testable import AnthropicClient

/// Stub de rede: nenhuma requisição sai do processo. Estado compartilhado, por isso a suíte é `.serialized`.
final class StubProtocol: URLProtocol, @unchecked Sendable {
    // @unchecked: o estado estático é protegido por `lock` e usado só por suítes `.serialized`.
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (Int, [String: String], Data))?
    nonisolated(unsafe) static var requests: [URLRequest] = []
    static let lock = NSLock()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        StubProtocol.lock.lock()
        StubProtocol.requests.append(request)
        let handler = StubProtocol.handler
        StubProtocol.lock.unlock()
        do {
            guard let handler else { throw URLError(.badServerResponse) }
            let (status, headers, data) = try handler(request)
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) else {
                throw URLError(.badServerResponse)
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}

    static func reset(_ h: @escaping @Sendable (URLRequest) throws -> (Int, [String: String], Data)) {
        lock.lock(); defer { lock.unlock() }
        handler = h
        requests = []
    }
    static var count: Int { lock.lock(); defer { lock.unlock() }; return requests.count }
}

/// Registra as esperas pedidas (sem esperar de verdade).
actor Sleeps {
    private(set) var values: [Double] = []
    func add(_ v: Double) { values.append(v) }
}

@Suite(.serialized) struct HTTPClientTests {
    static let okBody = Data(#"{"id":"m","model":"claude-sonnet-5-5","content":[{"type":"text","text":"oi"}],"stop_reason":"end_turn","usage":{"input_tokens":1,"output_tokens":2}}"#.utf8)

    private func makeClient(betas: [String] = [], sleeps: Sleeps = Sleeps()) -> (AnthropicHTTPClient, Sleeps) {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubProtocol.self]
        let client = AnthropicHTTPClient(
            session: URLSession(configuration: config),
            endpoint: URL(string: "https://stub.invalid/v1/messages") ?? URL(fileURLWithPath: "/"),
            betas: betas, retry: RetryPolicy(jitter: { _ in 0 }), sleep: { await sleeps.add($0) })
        return (client, sleeps)
    }

    private func request() throws -> MessagesRequest {
        try RequestBuilder.build(AgentRequest(
            system: "s", messages: [ConversationMessage(role: .user, blocks: [.text("oi")])],
            model: "claude-sonnet-5-5", effort: "medium", maxTokens: 100, singleActionPerTurn: true))
    }

    @Test func sucessoEHeadersExatos() async throws {
        StubProtocol.reset { _ in (200, [:], Self.okBody) }
        let (client, _) = makeClient()
        let r = try await client.send(request(), apiKey: "sk-ant-TESTE")
        #expect(r.stopReason == "end_turn")
        let req = try #require(StubProtocol.requests.first)
        #expect(req.httpMethod == "POST")
        #expect(req.url?.absoluteString == "https://stub.invalid/v1/messages")
        #expect(req.value(forHTTPHeaderField: "x-api-key") == "sk-ant-TESTE")
        #expect(req.value(forHTTPHeaderField: "anthropic-version") == AnthropicHTTPClient.apiVersion)
        #expect(req.value(forHTTPHeaderField: "content-type") == "application/json")
        #expect(req.value(forHTTPHeaderField: "anthropic-beta") == nil)
        #expect(req.timeoutInterval == 120)
        #expect(StubProtocol.count == 1)
    }

    @Test func betaSoQuandoLigado() async throws {
        StubProtocol.reset { _ in (200, [:], Self.okBody) }
        let (client, _) = makeClient(betas: ["server-side-fallback-2026-07-01"])
        _ = try await client.send(request(), apiKey: "k")
        #expect(StubProtocol.requests.first?.value(forHTTPHeaderField: "anthropic-beta") == "server-side-fallback-2026-07-01")
    }

    @Test func rateLimitComRetryAfterRespeitaAEspera() async throws {
        let calls = Counter()
        StubProtocol.reset { _ in calls.next() == 1 ? (429, ["retry-after": "1"], Data("{}".utf8)) : (200, [:], Self.okBody) }
        let (client, sleeps) = makeClient()
        _ = try await client.send(request(), apiKey: "k")
        #expect(StubProtocol.count == 2)
        #expect(await sleeps.values == [1])
    }

    @Test func overloaded529FazRetryEDepoisOk() async throws {
        let calls = Counter()
        StubProtocol.reset { _ in calls.next() == 1 ? (529, [:], Data()) : (200, [:], Self.okBody) }
        let (client, sleeps) = makeClient()
        _ = try await client.send(request(), apiKey: "k")
        #expect(StubProtocol.count == 2)
        #expect(await sleeps.values == [1])
    }

    @Test func backoffExponencialEEsgotaEm3Retries() async throws {
        StubProtocol.reset { _ in (503, [:], Data()) }
        let (client, sleeps) = makeClient()
        await #expect(throws: AnthropicError.server(503)) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 4)
        #expect(await sleeps.values == [1, 2, 4])
    }

    @Test(arguments: [(500, AnthropicError.server(500)), (502, .server(502)), (529, .overloaded)])
    func erros5xxViramTipados(status: Int, expected: AnthropicError) async throws {
        StubProtocol.reset { _ in (status, [:], Data()) }
        let (client, _) = makeClient()
        await #expect(throws: expected) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 4)
    }

    @Test func rateLimitEsgotadoViraRateLimited() async throws {
        StubProtocol.reset { _ in (429, [:], Data()) }
        let (client, sleeps) = makeClient()
        await #expect(throws: AnthropicError.rateLimited) { _ = try await client.send(request(), apiKey: "k") }
        #expect(await sleeps.values == [1, 2, 4])
    }

    @Test func retryAfterGrandeEhLimitado() async throws {
        let calls = Counter()
        StubProtocol.reset { _ in calls.next() == 1 ? (429, ["retry-after": "9999"], Data()) : (200, [:], Self.okBody) }
        let (client, sleeps) = makeClient()
        _ = try await client.send(request(), apiKey: "k")
        #expect(await sleeps.values == [60])
    }

    @Test func erro400SemRetryComMensagemDaApi() async throws {
        let body = Data(#"{"type":"error","error":{"type":"invalid_request_error","message":"max_tokens inválido"}}"#.utf8)
        StubProtocol.reset { _ in (400, [:], body) }
        let (client, sleeps) = makeClient()
        await #expect(throws: AnthropicError.invalidRequest("max_tokens inválido")) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 1)
        #expect(await sleeps.values.isEmpty)
    }

    @Test(arguments: [401, 403])
    func authSemRetry(status: Int) async throws {
        StubProtocol.reset { _ in (status, [:], Data()) }
        let (client, _) = makeClient()
        await #expect(throws: AnthropicError.auth) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 1)
    }

    @Test func erro413SemRetry() async throws {
        StubProtocol.reset { _ in (413, [:], Data()) }
        let (client, _) = makeClient()
        await #expect(throws: AnthropicError.payloadTooLarge) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 1)
    }

    @Test func timeoutFazRetryEViraNetwork() async throws {
        StubProtocol.reset { _ in throw URLError(.timedOut) }
        let (client, _) = makeClient()
        await #expect(throws: AnthropicError.network("tempo esgotado")) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 4)
    }

    @Test func cancelamentoPropagaSemRetry() async throws {
        StubProtocol.reset { _ in throw URLError(.cancelled) }
        let (client, sleeps) = makeClient()
        await #expect(throws: CancellationError.self) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 1)
        #expect(await sleeps.values.isEmpty)
    }

    @Test func tarefaJaCanceladaNaoEnviaNada() async throws {
        StubProtocol.reset { _ in (200, [:], Self.okBody) }
        let (client, _) = makeClient()
        let req = try request()
        let task = Task { () async throws -> MessagesResponse in
            try await Task.sleep(for: .seconds(5))
            return try await client.send(req, apiKey: "k")
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { _ = try await task.value }
        #expect(StubProtocol.count == 0)
    }

    @Test func jsonInvalidoViraDecodingSemRetry() async throws {
        StubProtocol.reset { _ in (200, [:], Data("não é json".utf8)) }
        let (client, _) = makeClient()
        await #expect(throws: AnthropicError.decoding("JSON inesperado")) { _ = try await client.send(request(), apiKey: "k") }
        #expect(StubProtocol.count == 1)
    }

    @Test func mensagensDeErroNaoVazamAChave() {
        let all: [AnthropicError] = [.missingAPIKey, .auth, .invalidRequest("x"), .rateLimited, .overloaded,
                                     .server(500), .payloadTooLarge, .network("x"), .decoding("x"), .unexpectedStopReason("x")]
        for e in all { #expect(!e.message.contains("sk-ant")) }
    }

    @Test func provedorSemChaveLanca() async throws {
        StubProtocol.reset { _ in (200, [:], Self.okBody) }
        let (client, _) = makeClient()
        let provider = AnthropicLLMProvider(client: client, keys: FakeKeys(key: nil))
        await #expect(throws: AnthropicError.missingAPIKey) {
            _ = try await provider.send(AgentRequest(system: "s", messages: [ConversationMessage(role: .user, blocks: [.text("a")])],
                                                     model: "m", effort: "medium", maxTokens: 10, singleActionPerTurn: true))
        }
        #expect(StubProtocol.count == 0)
    }

    @Test func provedorFimAFim() async throws {
        StubProtocol.reset { _ in (200, [:], Self.okBody) }
        let (client, _) = makeClient()
        let provider = AnthropicLLMProvider(client: client, keys: FakeKeys(key: "sk-ant-TESTE"))
        #expect(provider.descriptor == ProviderDescriptor(id: .anthropic, model: "claude-sonnet-5-5", supportsSingleActionPerTurn: true))
        let r = try await provider.send(AgentRequest(system: "s", messages: [ConversationMessage(role: .user, blocks: [.text("a")])],
                                                     model: "claude-sonnet-5-5", effort: "medium", maxTokens: 10, singleActionPerTurn: true))
        #expect(r.items == [.text("oi")] && r.stop == .endTurn)
        #expect(r.usage == UsageRecord(model: "claude-sonnet-5-5", inputTokens: 1, outputTokens: 2))
    }
}

struct FakeKeys: APIKeyProviding {
    var key: String?
    func apiKey() throws -> String? { key }
}

/// Contador seguro para usar dentro dos handlers do stub.
final class Counter: @unchecked Sendable {
    // @unchecked: acesso sempre sob `lock`.
    private let lock = NSLock()
    private var n = 0
    func next() -> Int { lock.lock(); defer { lock.unlock() }; n += 1; return n }
}
