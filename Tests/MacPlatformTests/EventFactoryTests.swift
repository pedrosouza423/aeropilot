import AgentCore
import CoreGraphics
import Testing
@testable import MacPlatform

/// Cria CGEvents sem postar nenhum.
struct EventFactoryTests {
    let src = EventFactory.makeSource()

    @Test func todoEventoTemAMarcaSintetica() throws {
        let events: [CGEvent?] = [
            EventFactory.mouseMove(source: src, to: CGPoint(x: 1, y: 2)),
            EventFactory.mouseButton(source: src, button: .left, down: true, at: .zero, clickState: 1, flags: []),
            EventFactory.key(source: src, keyCode: 0x00, down: true, flags: []),
            EventFactory.unicode(source: src, units: [0x61], down: true),
            EventFactory.scroll(source: src, dy: 1, dx: 0),
        ]
        for e in events {
            let event = try #require(e)
            #expect(event.getIntegerValueField(.eventSourceUserData) == 0xAE60)
        }
    }

    @Test func tiposDeEventoDoMouse() throws {
        let cases: [(MouseButton, Bool, CGEventType)] = [
            (.left, true, .leftMouseDown), (.left, false, .leftMouseUp),
            (.right, true, .rightMouseDown), (.right, false, .rightMouseUp),
            (.middle, true, .otherMouseDown), (.middle, false, .otherMouseUp),
        ]
        for (button, down, type) in cases {
            let e = try #require(EventFactory.mouseButton(source: src, button: button, down: down, at: .zero, clickState: 1, flags: []))
            #expect(e.type == type)
        }
    }

    @Test func clickStateEFlags() throws {
        let e = try #require(EventFactory.mouseButton(
            source: src, button: .left, down: true, at: CGPoint(x: 10, y: 20), clickState: 2,
            flags: EventFactory.flags([.command, .shift])))
        #expect(e.getIntegerValueField(.mouseEventClickState) == 2)
        #expect(e.flags.contains(.maskCommand) && e.flags.contains(.maskShift))
        #expect(!e.flags.contains(.maskAlternate))
        #expect(e.location == CGPoint(x: 10, y: 20))
    }

    @Test func mapeamentoDeFlags() {
        #expect(EventFactory.flag(.command) == .maskCommand)
        #expect(EventFactory.flag(.control) == .maskControl)
        #expect(EventFactory.flag(.option) == .maskAlternate)
        #expect(EventFactory.flag(.shift) == .maskShift)
        #expect(EventFactory.flag(.function) == .maskSecondaryFn)
        #expect(EventFactory.flags([]) == [])
    }

    @Test func teclaCarregaKeycodeEEstado() throws {
        let e = try #require(EventFactory.key(source: src, keyCode: 0x24, down: false, flags: .maskCommand))
        #expect(e.type == .keyUp)
        #expect(e.getIntegerValueField(.keyboardEventKeycode) == 0x24)
        #expect(e.flags.contains(.maskCommand))
    }

    @Test func ordemDosModificadoresEFixa() {
        #expect(EventFactory.ordered([.command, .shift, .control]) == [.shift, .control, .command])
    }

    // MARK: type

    @Test func textoCurtoViraUmBloco() {
        #expect(EventFactory.typeSegments("Olá") == [.text(Array("Olá".utf16))])
    }

    @Test func quebraDeLinhaETabViramTeclas() {
        #expect(EventFactory.typeSegments("a\nb\tc") == [.text([0x61]), .returnKey, .text([0x62]), .tab, .text([0x63])])
        #expect(EventFactory.typeSegments("a\r\nb") == [.text([0x61]), .returnKey, .text([0x62])])
    }

    @Test func blocosTemNoMaximo20UnidadesESemPerderTexto() {
        let text = String(repeating: "ação ✓ ", count: 300)
        let segments = EventFactory.typeSegments(text)
        var joined: [UInt16] = []
        for s in segments {
            guard case let .text(u) = s else { Issue.record("segmento inesperado"); return }
            #expect(u.count <= 20)
            joined += u
        }
        #expect(joined == Array(text.utf16))
    }

    @Test func nuncaPartePareSubstituto() {
        // Emoji = 2 unidades UTF-16; força a fronteira cair no meio de um par.
        let text = String(repeating: "a", count: 19) + "🚀" + String(repeating: "🚀", count: 30)
        for s in EventFactory.typeSegments(text) {
            guard case let .text(u) = s else { continue }
            #expect(u.count <= 20)
            #expect(!UTF16.isLeadSurrogate(u[u.count - 1]), "bloco termina no meio de um par substituto")
            #expect(!UTF16.isTrailSurrogate(u[0]), "bloco começa no meio de um par substituto")
            #expect(String(utf16CodeUnits: u, count: u.count).unicodeScalars.allSatisfy { $0 != "\u{FFFD}" })
        }
    }

    @Test func textoVazioNaoGeraSegmentos() {
        #expect(EventFactory.typeSegments("").isEmpty)
    }
}
