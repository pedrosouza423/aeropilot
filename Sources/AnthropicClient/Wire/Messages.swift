import AgentCore
import Foundation

public struct WireMessage: Equatable, Sendable, Codable {
    public enum Role: String, Sendable, Codable { case user, assistant }
    public var role: Role
    public var content: [ContentBlock]
    public init(role: Role, content: [ContentBlock]) { self.role = role; self.content = content }
}

/// Configuração opcional de um membro do toolset (`configs`).
public struct ToolsetMemberConfig: Equatable, Sendable, Codable {
    public var enabled: Bool?
    public init(enabled: Bool? = nil) { self.enabled = enabled }
}

public enum ToolDefinition: Equatable, Sendable, Encodable {
    /// Serializa `{"type":"computer_toolset_20260801", …}` sem `name` nem dimensões.
    case computerToolset(configs: [String: ToolsetMemberConfig]?, cacheControl: CacheControl?)
    case custom(name: String, description: String, inputSchema: JSONValue, strict: Bool)

    public static let computerToolsetType = "computer_toolset_20260801"

    private enum CodingKeys: String, CodingKey {
        case type, configs, name, description, strict
        case cacheControl = "cache_control", inputSchema = "input_schema"
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .computerToolset(configs, cacheControl):
            try c.encode(Self.computerToolsetType, forKey: .type)
            try c.encodeIfPresent(configs, forKey: .configs)
            try c.encodeIfPresent(cacheControl, forKey: .cacheControl)
        case let .custom(name, description, inputSchema, strict):
            try c.encode(name, forKey: .name)
            try c.encode(description, forKey: .description)
            try c.encode(strict, forKey: .strict)
            try c.encode(inputSchema, forKey: .inputSchema)
        }
    }
}

/// Só `auto` (`any`/`tool` dão 400 nestes modelos). `disable_parallel_tool_use` só é emitido quando `true`.
public struct ToolChoice: Equatable, Sendable, Encodable {
    public var disableParallelToolUse: Bool
    public init(disableParallelToolUse: Bool) { self.disableParallelToolUse = disableParallelToolUse }
    private enum CodingKeys: String, CodingKey { case type, disableParallelToolUse = "disable_parallel_tool_use" }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("auto", forKey: .type)
        if disableParallelToolUse { try c.encode(true, forKey: .disableParallelToolUse) }
    }
}

/// Só `adaptive`, sem `display` (o padrão `omitted` basta; a UI nunca mostra thinking).
public struct ThinkingConfig: Equatable, Sendable, Encodable {
    public init() {}
    private enum CodingKeys: String, CodingKey { case type }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("adaptive", forKey: .type)
    }
}

public struct OutputConfig: Equatable, Sendable, Encodable {
    public var effort: String
    public init(effort: String) { self.effort = effort }
}

public struct MessagesRequest: Equatable, Sendable, Encodable {
    public var model: String
    public var maxTokens: Int
    public var system: [TextBlock]
    public var tools: [ToolDefinition]
    public var toolChoice: ToolChoice
    public var thinking: ThinkingConfig
    public var outputConfig: OutputConfig
    public var messages: [WireMessage]
    /// D7 (desligado na F0): `"default"` quando ligado.
    public var fallbacks: String?

    public init(model: String, maxTokens: Int, system: [TextBlock], tools: [ToolDefinition],
                toolChoice: ToolChoice, thinking: ThinkingConfig = ThinkingConfig(),
                outputConfig: OutputConfig, messages: [WireMessage], fallbacks: String? = nil) {
        self.model = model
        self.maxTokens = maxTokens
        self.system = system
        self.tools = tools
        self.toolChoice = toolChoice
        self.thinking = thinking
        self.outputConfig = outputConfig
        self.messages = messages
        self.fallbacks = fallbacks
    }

    private enum CodingKeys: String, CodingKey {
        case model, system, tools, thinking, messages, fallbacks
        case maxTokens = "max_tokens", toolChoice = "tool_choice", outputConfig = "output_config"
    }
}

public struct StopDetails: Equatable, Sendable, Codable {
    public var category: String?
    public init(category: String? = nil) { self.category = category }
}

/// Campos ausentes de cache valem 0.
public struct WireUsage: Equatable, Sendable, Codable {
    public var inputTokens: Int
    public var outputTokens: Int
    public var cacheCreationInputTokens: Int
    public var cacheReadInputTokens: Int

    public init(inputTokens: Int = 0, outputTokens: Int = 0,
                cacheCreationInputTokens: Int = 0, cacheReadInputTokens: Int = 0) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheCreationInputTokens = cacheCreationInputTokens
        self.cacheReadInputTokens = cacheReadInputTokens
    }

    private enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens", outputTokens = "output_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        inputTokens = try c.decodeIfPresent(Int.self, forKey: .inputTokens) ?? 0
        outputTokens = try c.decodeIfPresent(Int.self, forKey: .outputTokens) ?? 0
        cacheCreationInputTokens = try c.decodeIfPresent(Int.self, forKey: .cacheCreationInputTokens) ?? 0
        cacheReadInputTokens = try c.decodeIfPresent(Int.self, forKey: .cacheReadInputTokens) ?? 0
    }
}

public struct MessagesResponse: Equatable, Sendable, Codable {
    public var id: String?
    /// Modelo que respondeu (pode diferir do pedido com `fallbacks`); é este que precifica.
    public var model: String?
    public var role: String?
    public var content: [ContentBlock]
    /// Texto cru; valor desconhecido é tratado pelo adaptador, não aqui.
    public var stopReason: String?
    public var stopDetails: StopDetails?
    public var usage: WireUsage

    public init(id: String? = nil, model: String? = nil, role: String? = nil, content: [ContentBlock],
                stopReason: String?, stopDetails: StopDetails? = nil, usage: WireUsage = WireUsage()) {
        self.id = id
        self.model = model
        self.role = role
        self.content = content
        self.stopReason = stopReason
        self.stopDetails = stopDetails
        self.usage = usage
    }

    private enum CodingKeys: String, CodingKey {
        case id, model, role, content, usage
        case stopReason = "stop_reason", stopDetails = "stop_details"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id)
        model = try c.decodeIfPresent(String.self, forKey: .model)
        role = try c.decodeIfPresent(String.self, forKey: .role)
        content = try c.decodeIfPresent([ContentBlock].self, forKey: .content) ?? []
        stopReason = try c.decodeIfPresent(String.self, forKey: .stopReason)
        stopDetails = try c.decodeIfPresent(StopDetails.self, forKey: .stopDetails)
        usage = try c.decodeIfPresent(WireUsage.self, forKey: .usage) ?? WireUsage()
    }
}

public enum WireCoding {
    /// Chaves ordenadas e sem escapar `/`: JSON estável byte a byte (prompt caching).
    public static func makeEncoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return e
    }
    public static func makeDecoder() -> JSONDecoder { JSONDecoder() }
}
