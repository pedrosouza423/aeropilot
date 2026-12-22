import Testing
@testable import AgentCore

struct KeySpecTests {
    @Test func atalhoComum() throws {
        let c = try KeySpec.parse("ctrl+s")
        #expect(c.key?.code == 0x01)
        #expect(c.modifiers == [.control])
    }

    @Test func caseInsensitiveEEspacos() throws {
        let c = try KeySpec.parse("  Super + Shift + T ")
        #expect(c.key?.code == 0x11)
        #expect(c.modifiers == [.command, .shift])
    }

    @Test(arguments: ["super", "cmd", "command", "meta", "win"])
    func sinonimosDeCommand(token: String) throws {
        #expect(try KeySpec.parse("\(token)+n").modifiers == [.command])
    }

    @Test(arguments: [("ctrl", Modifier.control), ("control", .control), ("alt", .option), ("option", .option),
                      ("opt", .option), ("shift", .shift), ("fn", .function)])
    func demaisModificadores(token: String, expected: Modifier) throws {
        #expect(try KeySpec.parse("\(token)+a").modifiers == [expected])
    }

    @Test(arguments: [("Return", UInt16(0x24)), ("Enter", 0x24), ("KP_Enter", 0x4C), ("Tab", 0x30), ("space", 0x31),
                      ("BackSpace", 0x33), ("Backspace", 0x33), ("Delete", 0x33), ("Delete_Forward", 0x75),
                      ("KP_Delete", 0x75), ("Escape", 0x35), ("Esc", 0x35), ("Left", 0x7B), ("Right", 0x7C),
                      ("Down", 0x7D), ("Up", 0x7E), ("Home", 0x73), ("End", 0x77), ("Page_Up", 0x74),
                      ("Next", 0x79), ("F1", 0x7A), ("F12", 0x6F), ("F16", 0x6A)])
    func teclasEspeciais(token: String, code: UInt16) throws {
        #expect(try KeySpec.parse(token).key?.code == code)
    }

    @Test func letrasDigitosEPontuacao() throws {
        #expect(try KeySpec.parse("a").key?.code == 0x00)
        #expect(try KeySpec.parse("z").key?.code == 0x06)
        #expect(try KeySpec.parse("0").key?.code == 0x1D)
        #expect(try KeySpec.parse("9").key?.code == 0x19)
        #expect(try KeySpec.parse("ctrl+-").key?.code == 0x1B)
        #expect(try KeySpec.parse("period").key?.code == 0x2F)
        #expect(try KeySpec.parse("super+slash").key?.code == 0x2C)
    }

    @Test func maiusculaNaoAdicionaShift() throws {
        let c = try KeySpec.parse("T")
        #expect(c.key?.code == 0x11)
        #expect(c.modifiers.isEmpty)
    }

    @Test func soModificadoresEhValido() throws {
        let c = try KeySpec.parse("shift")
        #expect(c.key == nil)
        #expect(c.modifiers == [.shift])
    }

    @Test(arguments: ["foo", "ctrl+foo", "ctrl+", "+", "ctrl++s"])
    func tokenDesconhecido(spec: String) {
        #expect(throws: KeySpecError.self) { try KeySpec.parse(spec) }
    }

    @Test func nomeDoTokenDesconhecidoNoErro() {
        #expect(throws: KeySpecError.unknownKey("xyz")) { try KeySpec.parse("cmd+xyz") }
    }

    @Test func vazioEMaisDeUmaTecla() {
        #expect(throws: KeySpecError.empty) { try KeySpec.parse("   ") }
        #expect(throws: KeySpecError.multipleKeys("a", "b")) { try KeySpec.parse("a+b") }
    }

    @Test func normalizacaoUsaOrdemFixa() throws {
        #expect(KeySpec.normalize(try KeySpec.parse("fn+super+shift+alt+ctrl+Q")) == "ctrl+alt+shift+super+fn+q")
        #expect(KeySpec.normalize(try KeySpec.parse("cmd+q")) == "super+q")
        #expect(KeySpec.normalize(try KeySpec.parse("command+Q")) == "super+q")
        #expect(KeySpec.normalize(try KeySpec.parse("Enter")) == "return")
        #expect(KeySpec.normalize(try KeySpec.parse("Delete")) == KeySpec.normalize(try KeySpec.parse("BackSpace")))
        #expect(KeySpec.normalize(try KeySpec.parse("shift")) == "shift")
    }

    @Test func keycodesDeModificadores() {
        #expect(Modifier.command.keyCode == 0x37)
        #expect(Modifier.control.keyCode == 0x3B)
        #expect(Modifier.option.keyCode == 0x3A)
        #expect(Modifier.shift.keyCode == 0x38)
        #expect(Modifier.function.keyCode == 0x3F)
    }
}
