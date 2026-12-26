import AgentCore
import Foundation

public struct CacheControl: Equatable, Sendable, Codable {
    public var type: String
    public static let ephemeral = CacheControl(type: "ephemeral")
    public init(type: String) { self.type = type }
}

public struct TextBlock: Equatable, Sendable, Codable {
    public var text: String
    public var cacheControl: CacheControl?
    public init(text: String, cacheControl: CacheControl? = nil) {
        self.text = text
        self.cacheControl = cacheControl
    }
    enum CodingKeys: String, CodingKey { case type, text, cacheControl = "cache_control" }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        cacheControl = try c.decodeIfPresent(CacheControl.self, forKey: .cacheControl)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("text", forKey: .type)
        try c.encode(text, forKey: .text)
        try c.encodeIfPresent(cacheControl, forKey: .cacheControl)
    }
}

public struct ImageBlock: Equatable, Sendable, Codable {
    public var mediaType: String
    /// Base64.
    public var data: String
    public init(mediaType: String, data: String) { self.mediaType = mediaType; self.data = data }
    enum CodingKeys: String, CodingKey { case type, source }
    enum SourceKeys: String, CodingKey { case type, mediaType = "media_type", data }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let s = try c.nestedContainer(keyedBy: SourceKeys.self, forKey: .source)
        mediaType = try s.decode(String.self, forKey: .mediaType)
        data = try s.decode(String.self, forKey: .data)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("image", forKey: .type)
        var s = c.nestedContainer(keyedBy: SourceKeys.self, forKey: .source)
        try s.encode("base64", forKey: .type)
        try s.encode(mediaType, forKey: .mediaType)
        try s.encode(data, forKey: .data)
    }
}

/// `thinking` / `redacted_thinking` / desconhecido: o objeto JSON bruto, reemitido sem alteração.
public struct RawBlock: Equatable, Sendable, Codable {
    public var raw: JSONValue
    public init(raw: JSONValue) { self.raw = raw }
    public init(from decoder: Decoder) throws { raw = try JSONValue(from: decoder) }
    public func encode(to encoder: Encoder) throws { try raw.encode(to: encoder) }

    /// Só para testes e diagnóstico; nunca exibir na UI (spec 03).
    public var signature: String? { raw["signature"]?.stringValue }
}

public struct ToolUseBlock: Equatable, Sendable, Codable {
    public var id: String
    public var name: String
    public var input: JSONValue
    /// `"computer"` para membros do toolset; nil para ferramentas próprias.
    public var toolsetName: String?
    public init(id: String, name: String, input: JSONValue, toolsetName: String? = nil) {
        self.id = id
        self.name = name
        self.input = input
        self.toolsetName = toolsetName
    }
    enum CodingKeys: String, CodingKey { case type, id, name, input, toolsetName = "toolset_name" }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        input = try c.decodeIfPresent(JSONValue.self, forKey: .input) ?? .object([:])
        toolsetName = try c.decodeIfPresent(String.self, forKey: .toolsetName)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("tool_use", forKey: .type)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(input, forKey: .input)
        try c.encodeIfPresent(toolsetName, forKey: .toolsetName)
    }
}

public enum ToolResultContent: Equatable, Sendable, Codable {
    case string(String)
    case blocks([ContentBlock])

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { self = .string(s) }
        else { self = .blocks(try c.decode([ContentBlock].self)) }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case let .string(s): try c.encode(s)
        case let .blocks(b): try c.encode(b)
        }
    }
}

public struct ToolResultBlock: Equatable, Sendable, Codable {
    public var toolUseID: String
    /// `"computer"` obrigatório nos resultados de membros do toolset; nunca nas ferramentas próprias.
    public var toolsetName: String?
    public var isError: Bool?
    public var content: ToolResultContent
    public init(toolUseID: String, toolsetName: String? = nil, isError: Bool? = nil, content: ToolResultContent) {
        self.toolUseID = toolUseID
        self.toolsetName = toolsetName
        self.isError = isError
        self.content = content
    }
    enum CodingKeys: String, CodingKey {
        case type, content
        case toolUseID = "tool_use_id", toolsetName = "toolset_name", isError = "is_error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        toolUseID = try c.decode(String.self, forKey: .toolUseID)
        toolsetName = try c.decodeIfPresent(String.self, forKey: .toolsetName)
        isError = try c.decodeIfPresent(Bool.self, forKey: .isError)
        content = try c.decodeIfPresent(ToolResultContent.self, forKey: .content) ?? .string("")
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode("tool_result", forKey: .type)
        try c.encode(toolUseID, forKey: .toolUseID)
        try c.encodeIfPresent(toolsetName, forKey: .toolsetName)
        try c.encodeIfPresent(isError, forKey: .isError)
        try c.encode(content, forKey: .content)
    }
}

/// Bloco de conteúdo, decodificado pelo campo `type`. Tipos desconhecidos viram `.unknown` (JSON bruto).
public enum ContentBlock: Equatable, Sendable, Codable {
    case text(TextBlock)
    case image(ImageBlock)
    case thinking(RawBlock)
    case redactedThinking(RawBlock)
    case toolUse(ToolUseBlock)
    case toolResult(ToolResultBlock)
    case unknown(JSONValue)

    private enum TypeKey: String, CodingKey { case type }

    public init(from decoder: Decoder) throws {
        let type = try decoder.container(keyedBy: TypeKey.self).decodeIfPresent(String.self, forKey: .type)
        switch type {
        case "text": self = .text(try TextBlock(from: decoder))
        case "image": self = .image(try ImageBlock(from: decoder))
        case "thinking": self = .thinking(try RawBlock(from: decoder))
        case "redacted_thinking": self = .redactedThinking(try RawBlock(from: decoder))
        case "tool_use": self = .toolUse(try ToolUseBlock(from: decoder))
        case "tool_result": self = .toolResult(try ToolResultBlock(from: decoder))
        default: self = .unknown(try JSONValue(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case let .text(b): try b.encode(to: encoder)
        case let .image(b): try b.encode(to: encoder)
        case let .thinking(b): try b.encode(to: encoder)
        case let .redactedThinking(b): try b.encode(to: encoder)
        case let .toolUse(b): try b.encode(to: encoder)
        case let .toolResult(b): try b.encode(to: encoder)
        case let .unknown(v): try v.encode(to: encoder)
        }
    }
}
