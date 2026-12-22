import AgentCore
import Foundation
import Testing
@testable import AnthropicClient

private let tinyImage = ContentBlock.image(ImageBlock(mediaType: "image/jpeg", data: "/9j/AAAA"))

private func firstUser() -> WireMessage {
    WireMessage(role: .user, content: [
        .text(TextBlock(text: "abra o TextEdit\n\n[Contexto: app em primeiro plano: Finder; tela 1389×868 px]")),
        tinyImage,
    ])
}

private func request(disableParallel: Bool, messages: [WireMessage]) -> MessagesRequest {
    MessagesRequest(
        model: "claude-sonnet-5-5", maxTokens: 16000,
        system: [TextBlock(text: "<system prompt v1>", cacheControl: .ephemeral)],
        tools: ToolSchemas.tools(),
        toolChoice: ToolChoice(disableParallelToolUse: disableParallel),
        outputConfig: OutputConfig(effort: "medium"),
        messages: messages)
}

/// Igualdade estrutural E textual (chaves ordenadas) com a fixture.
private func expectGolden(_ req: MessagesRequest, _ fixture: String) throws {
    let expected = try Fixtures.json(fixture)
    let encoded = try WireCoding.makeEncoder().encode(req)
    let actual = try JSONDecoder().decode(JSONValue.self, from: encoded)
    #expect(actual == expected)
    #expect(String(decoding: encoded, as: UTF8.self) == (try Fixtures.string(expected)))
}

struct WireGoldenTests {
    @Test func primeiroTurnoModoTodas() throws {
        try expectGolden(request(disableParallel: true, messages: [firstUser()]), "request_first_turn.json")
    }

    @Test func primeiroTurnoModoRiskyOnly() throws {
        try expectGolden(request(disableParallel: false, messages: [firstUser()]), "request_first_turn_risky_only.json")
    }

    @Test func turnoComResultados() throws {
        let messages = [
            firstUser(),
            WireMessage(role: .assistant, content: [
                .thinking(RawBlock(raw: .object(["type": .string("thinking"), "thinking": .string(""),
                                                 "signature": .string("EqQBCkYIBxgCKkA-assinatura-opaca")]))),
                .text(TextBlock(text: "Vou abrir o TextEdit.")),
                .toolUse(ToolUseBlock(id: "toolu_01", name: "open_application", input: .object(["name": .string("TextEdit")]))),
            ]),
            WireMessage(role: .user, content: [
                .toolResult(ToolResultBlock(toolUseID: "toolu_01", content: .blocks([
                    .text(TextBlock(text: "OK")),
                    .image(ImageBlock(mediaType: "image/jpeg", data: "/9j/BBBB")),
                ]))),
            ]),
            WireMessage(role: .assistant, content: [
                .text(TextBlock(text: "Vou clicar em Novo documento.")),
                .toolUse(ToolUseBlock(id: "toolu_02", name: "left_click",
                                      input: .object(["coordinate": .array([.number(412), .number(230)])]),
                                      toolsetName: "computer")),
            ]),
            WireMessage(role: .user, content: [
                .toolResult(ToolResultBlock(toolUseID: "toolu_02", toolsetName: "computer", isError: true,
                                            content: .string("Negado pelo usuário."))),
            ]),
        ]
        try expectGolden(request(disableParallel: true, messages: messages), "request_tool_results.json")
    }

    @Test func codificacaoEhEstavelByteAByte() throws {
        let r = request(disableParallel: true, messages: [firstUser()])
        let a = try WireCoding.makeEncoder().encode(r)
        for _ in 0..<5 { #expect(try WireCoding.makeEncoder().encode(r) == a) }
    }
}

struct ForbiddenFieldsTests {
    static let forbidden = ["temperature", "top_p", "top_k", "budget_tokens", "display_width_px",
                            "display_height_px", "display_number", "enable_zoom"]

    /// Varre o JSON gerado atrás de campos proibidos (spec 03, "Proibido enviar").
    private func scan(_ v: JSONValue, path: String = "$", into found: inout [String]) {
        switch v {
        case let .object(o):
            for (k, child) in o {
                if Self.forbidden.contains(k) { found.append("\(path).\(k)") }
                scan(child, path: "\(path).\(k)", into: &found)
            }
        case let .array(a): for (i, child) in a.enumerated() { scan(child, path: "\(path)[\(i)]", into: &found) }
        default: break
        }
    }

    @Test(arguments: [true, false])
    func nenhumCampoProibido(disableParallel: Bool) throws {
        let r = request(disableParallel: disableParallel, messages: [firstUser()])
        let json = try JSONDecoder().decode(JSONValue.self, from: WireCoding.makeEncoder().encode(r))
        var found: [String] = []
        scan(json, into: &found)
        #expect(found.isEmpty, "campos proibidos: \(found)")

        // Estrutura: toolset sem `name`, thinking adaptive sem `display`, tool_choice só `auto`,
        // nenhuma ferramenta própria chamada `computer`, última mensagem do usuário (sem prefill).
        let tools = try #require(json["tools"])
        guard case let .array(list) = tools else { Issue.record("tools não é array"); return }
        let toolset = try #require(list.first)
        #expect(toolset["type"]?.stringValue == "computer_toolset_20260801")
        #expect(toolset["name"] == nil)
        #expect(!list.contains { $0["name"]?.stringValue == "computer" })
        #expect(json["thinking"] == .object(["type": .string("adaptive")]))
        #expect(json["tool_choice"]?["type"]?.stringValue == "auto")
        if case let .array(msgs)? = json["messages"] { #expect(msgs.last?["role"]?.stringValue == "user") }
    }

    @Test func disableParallelSoApareceNoModoTodas() throws {
        let on = try Fixtures.string(request(disableParallel: true, messages: [firstUser()]))
        let off = try Fixtures.string(request(disableParallel: false, messages: [firstUser()]))
        #expect(on.contains("\"disable_parallel_tool_use\":true"))
        #expect(!off.contains("disable_parallel_tool_use"))
    }

    @Test func fallbacksDesligadoPorPadrao() throws {
        #expect(!(try Fixtures.string(request(disableParallel: true, messages: [firstUser()]))).contains("fallbacks"))
    }
}

struct WireDecodingTests {
    private func decode(_ name: String) throws -> MessagesResponse {
        try WireCoding.makeDecoder().decode(MessagesResponse.self, from: Fixtures.dataWithoutComment(name))
    }

    @Test func loteComToolUseEPorTipoDeBloco() throws {
        let r = try decode("response_tool_use_batch.json")
        #expect(r.stopReason == "tool_use")
        #expect(r.content.count == 4)
        guard case let .thinking(t) = r.content[0] else { Issue.record("bloco 0 não é thinking"); return }
        #expect(t.signature == "EqQBCkYIBxgCKkA-assinatura-opaca")
        guard case let .text(text) = r.content[1] else { Issue.record("bloco 1 não é text"); return }
        #expect(text.text == "Vou clicar no botão 'Novo documento'.")
        guard case let .toolUse(computer) = r.content[2] else { Issue.record("bloco 2 não é tool_use"); return }
        #expect(computer.toolsetName == "computer" && computer.name == "left_click")
        #expect(computer.input["text"]?.stringValue == "shift")
        guard case let .toolUse(own) = r.content[3] else { Issue.record("bloco 3 não é tool_use"); return }
        #expect(own.toolsetName == nil && own.name == "ask_user")
        #expect(own.input["details"] == .null)
        // Campo desconhecido em usage é ignorado.
        #expect(r.usage == WireUsage(inputTokens: 6311, outputTokens: 318, cacheCreationInputTokens: 5120, cacheReadInputTokens: 0))
    }

    @Test func endTurn() throws {
        let r = try decode("response_end_turn.json")
        #expect(r.stopReason == "end_turn")
        #expect(r.usage == WireUsage(inputTokens: 1200, outputTokens: 40))
    }

    @Test func recusaComCategoria() throws {
        let r = try decode("response_refusal.json")
        #expect(r.stopReason == "refusal")
        #expect(r.stopDetails?.category == "cyber")
        #expect(r.content.isEmpty)
    }

    @Test func usageSemCamposDeCacheViraZero() throws {
        let u = try WireCoding.makeDecoder().decode(WireUsage.self, from: Data("{\"input_tokens\": 3}".utf8))
        #expect(u == WireUsage(inputTokens: 3, outputTokens: 0, cacheCreationInputTokens: 0, cacheReadInputTokens: 0))
    }

    @Test func usageComCacheEModeloDaResposta() throws {
        let r = try decode("response_usage_cache.json")
        #expect(r.model == "claude-opus-5-5")
        #expect(r.usage == WireUsage(inputTokens: 100, outputTokens: 20, cacheCreationInputTokens: 4520, cacheReadInputTokens: 38400))
    }

    @Test func blocoDesconhecidoEPreservado() throws {
        let r = try decode("response_unknown_block.json")
        guard case .redactedThinking = r.content[0] else { Issue.record("bloco 0 não é redacted_thinking"); return }
        guard case let .unknown(raw) = r.content[1] else { Issue.record("bloco 1 não é desconhecido"); return }
        #expect(raw["type"]?.stringValue == "bloco_do_futuro")
        #expect(raw["texto"]?.stringValue == "açaí é \"bom\"/ok")
        guard case .text = r.content[2] else { Issue.record("bloco 2 não é text"); return }
    }

    @Test func campoDesconhecidoNaRaizEIgnorado() throws {
        let json = "{\"content\": [], \"stop_reason\": \"end_turn\", \"campo_novo\": {\"x\": 1}, \"usage\": {}}"
        let r = try WireCoding.makeDecoder().decode(MessagesResponse.self, from: Data(json.utf8))
        #expect(r.stopReason == "end_turn")
    }

    @Test func toolResultDecodificaStringEBlocos() throws {
        let s = try WireCoding.makeDecoder().decode(ContentBlock.self, from: Data(
            "{\"type\":\"tool_result\",\"tool_use_id\":\"t\",\"toolset_name\":\"computer\",\"is_error\":true,\"content\":\"x\"}".utf8))
        #expect(s == .toolResult(ToolResultBlock(toolUseID: "t", toolsetName: "computer", isError: true, content: .string("x"))))
        let b = try WireCoding.makeDecoder().decode(ContentBlock.self, from: Data(
            "{\"type\":\"tool_result\",\"tool_use_id\":\"t\",\"content\":[{\"type\":\"text\",\"text\":\"OK\"}]}".utf8))
        #expect(b == .toolResult(ToolResultBlock(toolUseID: "t", content: .blocks([.text(TextBlock(text: "OK"))]))))
    }
}

struct ThinkingPreservationTests {
    /// thinking, redacted_thinking e blocos desconhecidos voltam idênticos (estrutura e texto, com chaves ordenadas).
    @Test func idaEVoltaPreservaBlocosOpacos() throws {
        for name in ["response_tool_use_batch.json", "response_unknown_block.json"] {
            let original = try Fixtures.json(name)
            guard case let .array(blocks)? = original["content"] else { Issue.record("sem content em \(name)"); return }
            let r = try WireCoding.makeDecoder().decode(MessagesResponse.self, from: Fixtures.dataWithoutComment(name))
            let reencoded = try JSONDecoder().decode(JSONValue.self, from: WireCoding.makeEncoder().encode(r.content))
            guard case let .array(out) = reencoded else { Issue.record("content não é array"); return }
            for (i, block) in blocks.enumerated() {
                let type = block["type"]?.stringValue
                guard ["thinking", "redacted_thinking", "bloco_do_futuro"].contains(type) else { continue }
                #expect(out[i] == block, "bloco \(i) de \(name) mudou")
                #expect(try Fixtures.string(out[i]) == (try Fixtures.string(block)))
            }
        }
    }

    @Test func assinaturaNaoEAlterada() throws {
        let r = try WireCoding.makeDecoder().decode(MessagesResponse.self, from: Fixtures.dataWithoutComment("response_tool_use_batch.json"))
        let text = try Fixtures.string(r.content)
        #expect(text.contains("\"signature\":\"EqQBCkYIBxgCKkA-assinatura-opaca\""))
    }
}
