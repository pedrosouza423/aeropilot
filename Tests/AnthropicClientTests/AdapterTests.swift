import AgentCore
import Foundation
import Testing
@testable import AnthropicClient

private func decode(_ name: String) throws -> MessagesResponse {
    try WireCoding.makeDecoder().decode(MessagesResponse.self, from: Fixtures.dataWithoutComment(name))
}

struct ProviderAdapterTests {
    @Test func loteEmOrdemEThinkingSoNoOpaco() throws {
        let r = try ResponseTranslator.translate(decode("response_tool_use_batch.json"), requestedModel: "claude-sonnet-5-5")
        #expect(r.stop == .toolUse)
        #expect(r.items.count == 3)
        #expect(r.items[0] == .text("Vou clicar no botão 'Novo documento'."))
        #expect(r.items[1] == .action(callID: "toolu_01", .input(
            .click(button: .left, count: 1, at: PixelPoint(x: 412, y: 230), modifiers: [.shift]))))
        #expect(r.items[2] == .action(callID: "toolu_02", .askUser(
            AskRequest(question: "Qual janela?", kind: .clarification, details: nil))))
        // thinking nunca vira item; fica só no turno opaco, com a assinatura.
        let opaque = try #require({ () -> [JSONValue]? in
            if case let .array(a) = r.opaque.raw { return a } else { return nil } }())
        #expect(opaque.count == 4)
        #expect(opaque[0]["type"]?.stringValue == "thinking")
        #expect(opaque[0]["signature"]?.stringValue == "EqQBCkYIBxgCKkA-assinatura-opaca")
        #expect(!r.items.contains { if case .text(let t) = $0 { return t.contains("assinatura") } else { return false } })
    }

    @Test func usageEModeloDaResposta() throws {
        let r = try ResponseTranslator.translate(decode("response_usage_cache.json"), requestedModel: "claude-sonnet-5-5")
        #expect(r.usage == UsageRecord(model: "claude-opus-5-5", inputTokens: 100, outputTokens: 20,
                                       cacheCreationInputTokens: 4520, cacheReadInputTokens: 38400))
        #expect(r.stop == .endTurn)
    }

    @Test func recusa() throws {
        let r = try ResponseTranslator.translate(decode("response_refusal.json"), requestedModel: "m")
        #expect(r.stop == .refusal(category: "cyber"))
        #expect(r.items.isEmpty)
    }

    @Test func blocoDesconhecidoNaoViraItemMasFicaNoOpaco() throws {
        let r = try ResponseTranslator.translate(decode("response_unknown_block.json"), requestedModel: "m")
        #expect(r.items == [.text("Feito.")])
        guard case let .array(a) = r.opaque.raw else { Issue.record("opaco não é array"); return }
        #expect(a.count == 3 && a[1]["type"]?.stringValue == "bloco_do_futuro")
    }

    @Test func membroNaoSuportadoEFerramentaDesconhecidaViramUnsupported() throws {
        let content: [ContentBlock] = [
            .toolUse(ToolUseBlock(id: "a", name: "left_click_drag", input: .object([:]), toolsetName: "computer")),
            .toolUse(ToolUseBlock(id: "b", name: "left_click", input: .object(["coordinate": .string("x")]), toolsetName: "computer")),
            .toolUse(ToolUseBlock(id: "c", name: "ferramenta_x", input: .object([:]))),
            .toolUse(ToolUseBlock(id: "d", name: "open_application", input: .object(["name": .string("TextEdit")]))),
            .toolUse(ToolUseBlock(id: "e", name: "open_application", input: .object([:]))),
        ]
        let r = try ResponseTranslator.translate(MessagesResponse(content: content, stopReason: "tool_use"), requestedModel: "m")
        #expect(r.items[0] == .unsupported(callID: "a", description: "Ação não suportada nesta versão."))
        guard case .unsupported("b", _) = r.items[1] else { Issue.record("b deveria ser unsupported"); return }
        #expect(r.items[2] == .unsupported(callID: "c", description: "Ferramenta desconhecida: ferramenta_x."))
        #expect(r.items[3] == .action(callID: "d", .openApplication(name: "TextEdit")))
        guard case .unsupported("e", _) = r.items[4] else { Issue.record("e deveria ser unsupported"); return }
    }

    @Test func textoVazioNaoViraItem() throws {
        let r = try ResponseTranslator.translate(
            MessagesResponse(content: [.text(TextBlock(text: "  \n"))], stopReason: "end_turn"), requestedModel: "m")
        #expect(r.items.isEmpty)
    }

    @Test func stopSequenceViraEndTurnEDesconhecidoLanca() throws {
        let r = try ResponseTranslator.translate(MessagesResponse(content: [], stopReason: "stop_sequence"), requestedModel: "m")
        #expect(r.stop == .endTurn)
        #expect(throws: AnthropicError.unexpectedStopReason("novo_motivo")) {
            try ResponseTranslator.translate(MessagesResponse(content: [], stopReason: "novo_motivo"), requestedModel: "m")
        }
        #expect(throws: AnthropicError.unexpectedStopReason("(ausente)")) {
            try ResponseTranslator.translate(MessagesResponse(content: [], stopReason: nil), requestedModel: "m")
        }
    }

    @Test func maxTokensEPauseTurn() throws {
        #expect(try ResponseTranslator.translate(MessagesResponse(content: [], stopReason: "max_tokens"), requestedModel: "m").stop == .maxTokens)
        #expect(try ResponseTranslator.translate(MessagesResponse(content: [], stopReason: "pause_turn"), requestedModel: "m").stop == .pauseTurn)
    }
}

struct RequestBuilderTests {
    private let img = Data([0xFF, 0xD8, 0xFF, 0x00])  // base64 "/9j/AA=="

    /// Mesma conversa da fixture `request_tool_results.json`, em tipos neutros.
    private func neutralConversation() throws -> AgentRequest {
        let thinking = JSONValue.object(["type": .string("thinking"), "thinking": .string(""),
                                         "signature": .string("EqQBCkYIBxgCKkA-assinatura-opaca")])
        let turn1 = JSONValue.array([
            thinking,
            .object(["type": .string("text"), "text": .string("Vou abrir o TextEdit.")]),
            .object(["type": .string("tool_use"), "id": .string("toolu_01"), "name": .string("open_application"),
                     "input": .object(["name": .string("TextEdit")])]),
        ])
        let turn2 = JSONValue.array([
            .object(["type": .string("text"), "text": .string("Vou clicar em Novo documento.")]),
            .object(["type": .string("tool_use"), "id": .string("toolu_02"), "name": .string("left_click"),
                     "toolset_name": .string("computer"), "input": .object(["coordinate": .array([.number(412), .number(230)])])]),
        ])
        return AgentRequest(
            system: "<system prompt v1>",
            messages: [
                ConversationMessage(role: .user, blocks: [
                    .text("abra o TextEdit\n\n[Contexto: app em primeiro plano: Finder; tela 1389×868 px]"),
                    .image(ImageData(data: Data(base64Encoded: "/9j/AAAA") ?? Data(), mediaType: "image/jpeg")),
                ]),
                ConversationMessage(role: .assistant, blocks: [.assistantTurn(OpaqueTurn(raw: turn1))]),
                ConversationMessage(role: .user, blocks: [.toolOutcome(ToolOutcome(
                    callID: "toolu_01", isError: false, text: "OK",
                    image: ImageData(data: Data(base64Encoded: "/9j/BBBB") ?? Data(), mediaType: "image/jpeg")))]),
                ConversationMessage(role: .assistant, blocks: [.assistantTurn(OpaqueTurn(raw: turn2))]),
                ConversationMessage(role: .user, blocks: [.toolOutcome(ToolOutcome(
                    callID: "toolu_02", isError: true, text: "Negado pelo usuário."))]),
            ],
            model: "claude-sonnet-5-5", effort: "medium", maxTokens: 16000, singleActionPerTurn: true)
    }

    @Test func conversaNeutraGeraAFixtureGolden() throws {
        let wire = try RequestBuilder.build(neutralConversation())
        let actual = try JSONDecoder().decode(JSONValue.self, from: WireCoding.makeEncoder().encode(wire))
        #expect(actual == (try Fixtures.json("request_tool_results.json")))
    }

    @Test func toolsetNameSoNosResultadosDoToolset() throws {
        let wire = try RequestBuilder.build(neutralConversation())
        var found: [String: String?] = [:]
        for m in wire.messages { for case let .toolResult(r) in m.content { found[r.toolUseID] = .some(r.toolsetName) } }
        #expect(found["toolu_01"] == .some(nil))
        #expect(found["toolu_02"] == .some("computer"))
    }

    @Test func modoRiskyOnlyNaoDesligaParalelo() throws {
        var r = try neutralConversation()
        r.singleActionPerTurn = false
        let json = try Fixtures.string(RequestBuilder.build(r))
        #expect(!json.contains("disable_parallel_tool_use"))
    }

    @Test func semPrefillEConversaVazia() throws {
        var r = try neutralConversation()
        r.messages.removeLast()
        #expect(throws: AnthropicError.self) { try RequestBuilder.build(r) }
        r.messages = []
        #expect(throws: AnthropicError.self) { try RequestBuilder.build(r) }
    }

    @Test func turnoOpacoInvalidoLanca() throws {
        var r = try neutralConversation()
        r.messages[1] = ConversationMessage(role: .assistant, blocks: [.assistantTurn(OpaqueTurn(raw: .string("x")))])
        #expect(throws: AnthropicError.self) { try RequestBuilder.build(r) }
    }

    @Test func nuncaEnviaFallbacks() throws {
        #expect(!(try Fixtures.string(RequestBuilder.build(neutralConversation()))).contains("fallbacks"))
    }
}
