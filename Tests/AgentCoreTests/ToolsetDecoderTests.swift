import Testing
@testable import AgentCore

struct ToolsetDecoderTests {
    private func decode(_ name: String, _ input: JSONValue = .object([:])) throws -> InputAction {
        try ToolsetDecoder.decode(name: name, input: input)
    }
    private func coord(_ x: Double, _ y: Double) -> JSONValue { .array([.number(x), .number(y)]) }

    @Test func semParametros() throws {
        #expect(try decode("screenshot") == .screenshot)
        #expect(try decode("cursor_position") == .cursorPosition)
    }

    @Test func cliques() throws {
        #expect(try decode("left_click", .object(["coordinate": coord(412, 230)]))
                == .click(button: .left, count: 1, at: PixelPoint(x: 412, y: 230), modifiers: []))
        #expect(try decode("right_click", .object(["coordinate": coord(1, 2)]))
                == .click(button: .right, count: 1, at: PixelPoint(x: 1, y: 2), modifiers: []))
        #expect(try decode("double_click", .object(["coordinate": coord(1, 2), "text": .string("shift+ctrl")]))
                == .click(button: .left, count: 2, at: PixelPoint(x: 1, y: 2), modifiers: [.shift, .control]))
        // Sem coordenada: usa a posição atual do cursor.
        #expect(try decode("left_click") == .click(button: .left, count: 1, at: nil, modifiers: []))
        #expect(try decode("left_click", .object(["coordinate": .null, "text": .null]))
                == .click(button: .left, count: 1, at: nil, modifiers: []))
    }

    @Test func mouseMove() throws {
        #expect(try decode("mouse_move", .object(["coordinate": coord(5, 6)])) == .mouseMove(to: PixelPoint(x: 5, y: 6)))
        #expect(throws: ToolInputError.self) { try decode("mouse_move") }
    }

    @Test func typeMantemTextoExato() throws {
        let t = "Olá do AeroPilot\n\t açaí  "
        #expect(try decode("type", .object(["text": .string(t)])) == .type(text: t))
        #expect(throws: ToolInputError.self) { try decode("type") }
        #expect(throws: ToolInputError.self) { try decode("type", .object(["text": .number(1)])) }
    }

    @Test func keyComRepeat() throws {
        let a = try decode("key", .object(["text": .string("super+s")]))
        guard case let .key(chord, n) = a else { Issue.record("não é key"); return }
        #expect(chord.key?.code == 0x01 && chord.modifiers == [.command] && n == 1)
        guard case let .key(_, n5) = try decode("key", .object(["text": .string("Return"), "repeat": .number(5)])) else {
            Issue.record("não é key"); return
        }
        #expect(n5 == 5)
    }

    @Test(arguments: [0.0, 101.0, -1.0, 2.5])
    func repeatInvalido(n: Double) {
        #expect(throws: ToolInputError.self) { try decode("key", .object(["text": .string("a"), "repeat": .number(n)])) }
    }

    @Test func keyInvalida() {
        #expect(throws: ToolInputError.invalid("Tecla desconhecida: \"foo\".")) { try decode("key", .object(["text": .string("foo")])) }
        #expect(throws: ToolInputError.self) { try decode("key", .object(["text": .string("shift")])) }
        #expect(throws: ToolInputError.self) { try decode("key") }
    }

    @Test func scroll() throws {
        let a = try decode("scroll", .object(["scroll_direction": .string("down"), "scroll_amount": .number(3),
                                               "coordinate": coord(10, 20), "text": .string("alt")]))
        #expect(a == .scroll(direction: .down, amount: 3, at: PixelPoint(x: 10, y: 20), modifiers: [.option]))
        #expect(throws: ToolInputError.self) { try decode("scroll", .object(["scroll_direction": .string("diagonal"), "scroll_amount": .number(1)])) }
        #expect(throws: ToolInputError.self) { try decode("scroll", .object(["scroll_direction": .string("up")])) }
        #expect(throws: ToolInputError.self) { try decode("scroll", .object(["scroll_direction": .string("up"), "scroll_amount": .number(101)])) }
        #expect(throws: ToolInputError.self) { try decode("scroll", .object(["scroll_direction": .string("up"), "scroll_amount": .number(0)])) }
    }

    @Test func wait() throws {
        #expect(try decode("wait", .object(["duration": .number(1.5)])) == .wait(duration: 1.5))
        #expect(try decode("wait", .object(["duration": .number(300)])) == .wait(duration: 300))
        #expect(throws: ToolInputError.self) { try decode("wait", .object(["duration": .number(300.1)])) }
        #expect(throws: ToolInputError.self) { try decode("wait", .object(["duration": .number(-1)])) }
        #expect(throws: ToolInputError.self) { try decode("wait") }
    }

    @Test(arguments: ["zoom", "middle_click", "triple_click", "left_click_drag", "left_mouse_down",
                      "left_mouse_up", "hold_key", "inventada"])
    func membrosNaoSuportadosNaF0(name: String) {
        #expect(throws: ToolInputError.unsupportedMember(name)) { try decode(name) }
        #expect(ToolInputError.unsupportedMember(name).message == "Ação não suportada nesta versão.")
    }

    @Test(arguments: [
        JSONValue.array([.number(1)]), .array([.number(1), .number(2), .number(3)]),
        .array([.number(1.5), .number(2)]), .array([.string("1"), .number(2)]), .string("1,2"),
    ])
    func coordenadaInvalida(c: JSONValue) {
        #expect(throws: ToolInputError.self) { try decode("left_click", .object(["coordinate": c])) }
    }

    @Test func modificadorInvalido() {
        #expect(throws: ToolInputError.self) { try decode("left_click", .object(["text": .string("a")])) }
        #expect(throws: ToolInputError.self) { try decode("left_click", .object(["text": .string("foo")])) }
    }

    @Test func parseModifiers() throws {
        #expect(try KeySpec.parseModifiers("") == [])
        #expect(try KeySpec.parseModifiers("cmd+shift") == [.command, .shift])
        #expect(throws: KeySpecError.notAModifier("a")) { try KeySpec.parseModifiers("cmd+a") }
    }
}
