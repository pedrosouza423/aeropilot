import Foundation

/// Erros tipados da camada Anthropic. As mensagens (pt-BR) nunca incluem a API key, headers ou corpo da requisição.
public enum AnthropicError: Error, Equatable, Sendable {
    case missingAPIKey
    case auth
    case invalidRequest(String)
    case rateLimited
    case overloaded
    case server(Int)
    case payloadTooLarge
    case network(String)
    case decoding(String)
    case unexpectedStopReason(String)

    public var message: String {
        switch self {
        case .missingAPIKey: return "Falta a API key da Anthropic. Cadastre-a no painel."
        case .auth: return "A API key foi recusada (401/403). Confira a chave no painel."
        case let .invalidRequest(m): return "Requisição inválida: \(m)"
        case .rateLimited: return "Limite de requisições atingido (429). Tente de novo em instantes."
        case .overloaded: return "A API está sobrecarregada (529). Tente de novo em instantes."
        case let .server(code): return "Erro no servidor da API (HTTP \(code))."
        case .payloadTooLarge: return "Requisição grande demais (413); verifique o tamanho da captura."
        case let .network(m): return "Falha de rede: \(m)"
        case let .decoding(m): return "Resposta da API não pôde ser lida: \(m)"
        case let .unexpectedStopReason(r): return "Motivo de parada desconhecido: \(r)"
        }
    }
}

extension AnthropicError: LocalizedError {
    public var errorDescription: String? { message }
}
