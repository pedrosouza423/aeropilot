import AgentCore
import Foundation

/// `MessagesResponse` → `AgentResponse` neutro. `thinking`/desconhecidos ficam só em `opaque`, nunca em `items`.
public enum ResponseTranslator {
    public static func translate(_ r: MessagesResponse, requestedModel: String) throws -> AgentResponse {
        var items: [TurnItem] = []
        for block in r.content {
            switch block {
            case let .text(t):
                if !t.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { items.append(.text(t.text)) }
            case let .toolUse(u):
                items.append(item(for: u))
            case .thinking, .redactedThinking, .image, .toolResult, .unknown:
                break
            }
        }
        let raw: JSONValue
        do {
            raw = try WireCoding.makeDecoder().decode(JSONValue.self, from: WireCoding.makeEncoder().encode(r.content))
        } catch {
            throw AnthropicError.decoding("não foi possível preservar o turno do assistente")
        }
        let u = r.usage
        let usage = UsageRecord(model: r.model ?? requestedModel, inputTokens: u.inputTokens,
                                outputTokens: u.outputTokens, cacheCreationInputTokens: u.cacheCreationInputTokens,
                                cacheReadInputTokens: u.cacheReadInputTokens)
        return AgentResponse(items: items, stop: try stop(r), usage: usage, opaque: OpaqueTurn(raw: raw))
    }

    private static func stop(_ r: MessagesResponse) throws -> StopKind {
        switch r.stopReason {
        case "end_turn", "stop_sequence": return .endTurn
        case "tool_use": return .toolUse
        case "max_tokens": return .maxTokens
        case "pause_turn": return .pauseTurn
        case "refusal": return .refusal(category: r.stopDetails?.category)
        case let other: throw AnthropicError.unexpectedStopReason(other ?? "(ausente)")
        }
    }

    private static func item(for u: ToolUseBlock) -> TurnItem {
        switch u.toolsetName {
        case "computer"?:
            do {
                return .action(callID: u.id, .input(try ToolsetDecoder.decode(name: u.name, input: u.input)))
            } catch {
                return .unsupported(callID: u.id, description: error.message)
            }
        case nil:
            return ownTool(u)
        case let other?:
            return .unsupported(callID: u.id, description: "Conjunto de ferramentas desconhecido: \(other).")
        }
    }

    private static func ownTool(_ u: ToolUseBlock) -> TurnItem {
        switch u.name {
        case ToolSchemas.askUserName:
            guard case let .string(q)? = u.input["question"], !q.isEmpty else {
                return .unsupported(callID: u.id, description: "`ask_user` sem `question`.")
            }
            let kind = AskRequest.Kind(rawValue: u.input["kind"]?.stringValue ?? "") ?? .clarification
            return .action(callID: u.id, .askUser(AskRequest(question: q, kind: kind, details: u.input["details"]?.stringValue)))
        case ToolSchemas.openApplicationName:
            guard case let .string(n)? = u.input["name"], !n.isEmpty else {
                return .unsupported(callID: u.id, description: "`open_application` sem `name`.")
            }
            return .action(callID: u.id, .openApplication(name: n))
        default:
            return .unsupported(callID: u.id, description: "Ferramenta desconhecida: \(u.name).")
        }
    }
}
