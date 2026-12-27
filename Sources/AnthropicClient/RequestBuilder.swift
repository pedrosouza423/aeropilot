import AgentCore
import Foundation

/// `AgentRequest` neutro → `MessagesRequest` (spec 03, "Requisição"). Sem `fallbacks` (D7 desligado).
public enum RequestBuilder {
    public static func build(_ request: AgentRequest) throws -> MessagesRequest {
        guard let last = request.messages.last else {
            throw AnthropicError.invalidRequest("conversa vazia")
        }
        // Sem prefill: a última mensagem tem de ser do usuário.
        guard last.role == .user else {
            throw AnthropicError.invalidRequest("a última mensagem deve ser do usuário")
        }
        let toolsets = try toolsetByCallID(request.messages)
        let messages = try request.messages.map { try wireMessage($0, toolsets: toolsets) }
        return MessagesRequest(
            model: request.model,
            maxTokens: request.maxTokens,
            system: [TextBlock(text: request.system, cacheControl: .ephemeral)],
            tools: ToolSchemas.tools(),
            toolChoice: ToolChoice(disableParallelToolUse: request.singleActionPerTurn),
            outputConfig: OutputConfig(effort: request.effort),
            messages: messages)
    }

    /// `tool_use_id` → `toolset_name`, lido dos turnos do assistente já enviados.
    /// É assim que o resultado de um membro do toolset recebe `toolset_name: "computer"` e o de uma ferramenta própria não.
    private static func toolsetByCallID(_ messages: [ConversationMessage]) throws -> [String: String] {
        var map: [String: String] = [:]
        for m in messages {
            for case let .assistantTurn(opaque) in m.blocks {
                for case let .toolUse(t) in try contentBlocks(opaque) {
                    if let ts = t.toolsetName { map[t.id] = ts }
                }
            }
        }
        return map
    }

    private static func contentBlocks(_ opaque: OpaqueTurn) throws -> [ContentBlock] {
        guard case .array = opaque.raw else { throw AnthropicError.decoding("turno do assistente inválido") }
        do {
            let data = try WireCoding.makeEncoder().encode(opaque.raw)
            return try WireCoding.makeDecoder().decode([ContentBlock].self, from: data)
        } catch {
            throw AnthropicError.decoding("turno do assistente inválido")
        }
    }

    private static func wireMessage(_ m: ConversationMessage, toolsets: [String: String]) throws -> WireMessage {
        var content: [ContentBlock] = []
        for block in m.blocks {
            switch block {
            case let .text(t): content.append(.text(TextBlock(text: t)))
            case let .image(i): content.append(.image(image(i)))
            case let .toolOutcome(o): content.append(.toolResult(result(o, toolsetName: toolsets[o.callID])))
            case let .assistantTurn(opaque): content.append(contentsOf: try contentBlocks(opaque))
            }
        }
        return WireMessage(role: m.role == .user ? .user : .assistant, content: content)
    }

    private static func image(_ i: ImageData) -> ImageBlock {
        ImageBlock(mediaType: i.mediaType, data: i.data.base64EncodedString())
    }

    private static func result(_ o: ToolOutcome, toolsetName: String?) -> ToolResultBlock {
        let content: ToolResultContent
        if let img = o.image {
            var blocks: [ContentBlock] = []
            if let text = o.text { blocks.append(.text(TextBlock(text: text))) }
            blocks.append(.image(image(img)))
            content = .blocks(blocks)
        } else {
            content = .string(o.text ?? "")
        }
        return ToolResultBlock(toolUseID: o.callID, toolsetName: toolsetName,
                               isError: o.isError ? true : nil, content: content)
    }
}
