import Foundation

// Porta neutra de provedor (ADR-0006, spec 11). O core nunca vê JSON de provedor:
// nomes como `toolset_name`/`tool_use_id` existem só no target AnthropicClient.

public enum ProviderID: String, Codable, Sendable { case anthropic, openAI, local }

public struct ProviderDescriptor: Equatable, Sendable {
    public var id: ProviderID
    public var model: String
    public var supportsSingleActionPerTurn: Bool
    public init(id: ProviderID, model: String, supportsSingleActionPerTurn: Bool) {
        self.id = id
        self.model = model
        self.supportsSingleActionPerTurn = supportsSingleActionPerTurn
    }
}

public struct AskRequest: Equatable, Sendable {
    public enum Kind: String, Sendable { case clarification, confirmation }
    public var question: String
    public var kind: Kind
    public var details: String?
    public init(question: String, kind: Kind, details: String? = nil) {
        self.question = question
        self.kind = kind
        self.details = details
    }
}

public enum ProposedAction: Equatable, Sendable {
    case input(InputAction)
    case askUser(AskRequest)
    case openApplication(name: String)
}

public enum TurnItem: Equatable, Sendable {
    /// Única fonte de nota/progresso exibidos ao usuário.
    case text(String)
    case action(callID: String, ProposedAction)
    /// Ação do provedor sem mapeamento: erro explícito, nunca aproximação.
    case unsupported(callID: String, description: String)
}

public enum StopKind: Equatable, Sendable {
    case endTurn, toolUse, maxTokens, pauseTurn
    case refusal(category: String?)
}

/// Blocos do provedor (thinking, assinaturas, tipos desconhecidos) guardados para reenvio intacto.
public struct OpaqueTurn: Equatable, Sendable {
    public var raw: JSONValue
    public init(raw: JSONValue) { self.raw = raw }
}

public struct AgentResponse: Equatable, Sendable {
    public var items: [TurnItem]
    public var stop: StopKind
    public var usage: UsageRecord?
    public var opaque: OpaqueTurn
    public init(items: [TurnItem], stop: StopKind, usage: UsageRecord?, opaque: OpaqueTurn) {
        self.items = items
        self.stop = stop
        self.usage = usage
        self.opaque = opaque
    }
}

// MARK: Requisição neutra (subset mínimo da F0; spec 04 deixa a forma ao executor)

public struct ImageData: Equatable, Sendable {
    public var data: Data
    public var mediaType: String
    public init(data: Data, mediaType: String) { self.data = data; self.mediaType = mediaType }
}

/// Resultado de uma ação para devolver ao modelo.
public struct ToolOutcome: Equatable, Sendable {
    public var callID: String
    public var isError: Bool
    public var text: String?
    public var image: ImageData?
    public init(callID: String, isError: Bool, text: String? = nil, image: ImageData? = nil) {
        self.callID = callID
        self.isError = isError
        self.text = text
        self.image = image
    }
}

public enum Block: Equatable, Sendable {
    case text(String)
    case image(ImageData)
    case toolOutcome(ToolOutcome)
    /// Turno do assistente a reenviar exatamente como veio.
    case assistantTurn(OpaqueTurn)
}

public enum ConversationRole: String, Sendable { case user, assistant }

public struct ConversationMessage: Equatable, Sendable {
    public var role: ConversationRole
    public var blocks: [Block]
    public init(role: ConversationRole, blocks: [Block]) { self.role = role; self.blocks = blocks }
}

public struct AgentRequest: Equatable, Sendable {
    public var system: String
    public var messages: [ConversationMessage]
    public var model: String
    public var effort: String
    public var maxTokens: Int
    /// `true` no modo de confirmação `.all` (uma ação por turno).
    public var singleActionPerTurn: Bool
    public init(system: String, messages: [ConversationMessage], model: String, effort: String,
                maxTokens: Int, singleActionPerTurn: Bool) {
        self.system = system
        self.messages = messages
        self.model = model
        self.effort = effort
        self.maxTokens = maxTokens
        self.singleActionPerTurn = singleActionPerTurn
    }
}

public protocol LLMProviding: Sendable {
    var descriptor: ProviderDescriptor { get }
    func send(_ request: AgentRequest) async throws -> AgentResponse
}

/// Fornece a API key sem expor onde ela mora (Keychain no app, fake nos testes).
/// Nunca logar nem imprimir o valor.
public protocol APIKeyProviding: Sendable {
    /// `nil` quando não há chave salva.
    func apiKey() throws -> String?
}
