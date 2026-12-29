import AgentCore
import CoreGraphics
import Foundation
import Testing
@testable import MacPlatform

/// Grava um resumo de cada evento em vez de postá-lo: nenhum evento real chega ao sistema.
final class RecordingPoster: EventPosting, @unchecked Sendable {
    // @unchecked Sendable: todo acesso a `log` passa pelo `lock`.
    struct Posted: Equatable {
        var type: CGEventType
        var keyCode: Int64
        var flags: CGEventFlags
        var location: CGPoint
        var clickState: Int64
        var mark: Int64
    }
    private let lock = NSLock()
    private var log: [Posted] = []
    var onPost: (@Sendable (Int) -> Void)?

    var posted: [Posted] { lock.lock(); defer { lock.unlock() }; return log }

    func post(_ event: CGEvent) {
        lock.lock()
        log.append(Posted(type: event.type, keyCode: event.getIntegerValueField(.keyboardEventKeycode),
                          flags: event.flags, location: event.location,
                          clickState: event.getIntegerValueField(.mouseEventClickState),
                          mark: event.getIntegerValueField(.eventSourceUserData)))
        let n = log.count
        lock.unlock()
        onPost?(n)
    }
}

struct CGEventActuatorTests {
    let geometry = testGeometry

    private func make(trusted: Bool = true, poster: RecordingPoster = RecordingPoster(),
                      pause: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> (CGEventActuator, RecordingPoster) {
        (CGEventActuator(poster: poster, isTrusted: { trusted }, cursorLocation: { CGPoint(x: 768, y: 480) }, pause: pause), poster)
    }

    @Test func semAcessibilidadeNaoPostaENegaPermissao() async {
        let (a, poster) = make(trusted: false)
        await #expect(throws: ActuationError.permissionDenied) {
            _ = try await a.perform(.click(button: .left, count: 1, at: PixelPoint(x: 1, y: 1), modifiers: []), geometry: geometry)
        }
        #expect(poster.posted.isEmpty)
    }

    @Test func cliqueSimplesMoveEPressionaESolta() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.click(button: .left, count: 1, at: PixelPoint(x: 694, y: 434), modifiers: []), geometry: geometry)
        #expect(poster.posted.map(\.type) == [.mouseMoved, .leftMouseDown, .leftMouseUp])
        #expect(poster.posted.allSatisfy { $0.mark == 0xAE60 })
        // pixel (694,434) → centro do pixel em pontos
        #expect(abs(poster.posted[1].location.x - 768.5) < 1)
    }

    @Test func cliqueDuploUsaClickState12() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.click(button: .left, count: 2, at: nil, modifiers: []), geometry: geometry)
        #expect(poster.posted.map(\.type) == [.leftMouseDown, .leftMouseUp, .leftMouseDown, .leftMouseUp])
        #expect(poster.posted.map(\.clickState) == [1, 1, 2, 2])
        #expect(poster.posted[0].location == CGPoint(x: 768, y: 480)) // sem coordenada: posição atual
    }

    @Test func botaoDireitoComModificador() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.click(button: .right, count: 1, at: nil, modifiers: [.command]), geometry: geometry)
        #expect(poster.posted.map(\.type) == [.rightMouseDown, .rightMouseUp])
        #expect(poster.posted.allSatisfy { $0.flags.contains(.maskCommand) })
    }

    @Test func coordenadaForaDaTelaFalhaSemPostar() async {
        let (a, poster) = make()
        await #expect(throws: ActuationError.self) {
            _ = try await a.perform(.mouseMove(to: PixelPoint(x: 5000, y: 5)), geometry: geometry)
        }
        #expect(poster.posted.isEmpty)
    }

    @Test func atalhoPressionaModificadoresEmOrdemESoltaEmOrdemInversa() async throws {
        let (a, poster) = make()
        let chord = KeyChord(key: KeyCode(code: 0x01, name: "s"), modifiers: [.command, .shift])
        _ = try await a.perform(.key(chord, repeat: 1), geometry: geometry)
        #expect(poster.posted.map(\.type) == [.flagsChanged, .flagsChanged, .keyDown, .keyUp, .flagsChanged, .flagsChanged]) // o sistema converte teclas de modificador em flagsChanged
        #expect(poster.posted.map(\.keyCode) == [0x38, 0x37, 0x01, 0x01, 0x37, 0x38])
        #expect(poster.posted[2].flags.contains(.maskCommand) && poster.posted[2].flags.contains(.maskShift))
        #expect(!poster.posted[5].flags.contains(.maskShift)) // tudo solto no final
    }

    @Test func repeticaoDeTecla() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.key(KeyChord(key: KeyCode(code: 0x7D, name: "down"), modifiers: []), repeat: 3), geometry: geometry)
        #expect(poster.posted.count == 6)
    }

    @Test func scrollPostaUmEventoPorUnidade() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.scroll(direction: .down, amount: 4, at: nil, modifiers: []), geometry: geometry)
        #expect(poster.posted.count == 4)
        #expect(poster.posted.allSatisfy { $0.type == .scrollWheel })
    }

    @Test func membrosForaDaF0NaoPostam() async {
        let (a, poster) = make()
        let to = PixelPoint(x: 1, y: 1)
        for action in [InputAction.drag(from: to, to: to, modifiers: []), .leftMouseDown, .leftMouseUp,
                       .holdKey(KeyChord(key: nil, modifiers: [.shift]), duration: 1), .screenshot,
                       .zoom(region: PixelRect(x0: 0, y0: 0, x1: 10, y1: 10))] {
            await #expect(throws: ActuationError.self) { _ = try await a.perform(action, geometry: geometry) }
        }
        #expect(poster.posted.isEmpty)
    }

    @Test func cursorPositionConverteParaPixels() async throws {
        let (a, poster) = make()
        // (768, 480) pt na tela 1536×960 → pixel (694, 434) na imagem 1389×868
        #expect(try await a.perform(.cursorPosition, geometry: geometry) == "[694, 434]")
        #expect(poster.posted.isEmpty)
    }

    @Test func typeUsaBlocosUnicodeEMarcaCadaEvento() async throws {
        let (a, poster) = make()
        _ = try await a.perform(.type(text: "ação ✓ 🚀\nok"), geometry: geometry)
        // texto (down/up) + Return (down/up) + texto (down/up)
        #expect(poster.posted.count == 6)
        #expect(poster.posted.allSatisfy { $0.mark == 0xAE60 })
        #expect(poster.posted[2].keyCode == 0x24)
    }

    @Test func cancelarDuranteTypeLongoParaSemEventosExtrasENadaPreso() async throws {
        let poster = RecordingPoster()
        let holder = ActuatorHolder()
        let (a, _) = make(poster: poster, pause: { _ in
            // A cada intervalo entre blocos: no 3º, o usuário aperta Parar.
            if poster.posted.count >= 6 { await holder.actuator?.cancelAll() }
        })
        holder.actuator = a
        let text = String(repeating: "x", count: 2000)
        await #expect(throws: CancellationError.self) {
            _ = try await a.perform(.type(text: text), geometry: geometry)
        }
        // 2000 chars = 100 blocos = 200 eventos; parou logo após o 3º bloco.
        #expect(poster.posted.count < 20)
        let countAtStop = poster.posted.count
        try await Task.sleep(for: .milliseconds(50))
        #expect(poster.posted.count == countAtStop, "nenhum evento depois do cancelamento")
    }

    @Test func cancelarNoMeioDeUmAtalhoSoltaOsModificadores() async throws {
        let poster = RecordingPoster()
        let holder = ActuatorHolder()
        poster.onPost = { n in
            // Depois de pressionar os 2 modificadores, cancela antes da tecla.
            if n == 2 { holder.actuator?.raiseCancelFlag() }
        }
        let (a, _) = make(poster: poster)
        holder.actuator = a
        let chord = KeyChord(key: KeyCode(code: 0x01, name: "s"), modifiers: [.command, .shift])
        await #expect(throws: CancellationError.self) {
            _ = try await a.perform(.key(chord, repeat: 1), geometry: geometry)
        }
        // Estado final: o último evento de cada modificador deixa as flags sem ⌘ e ⇧.
        let last = try #require(poster.posted.last)
        #expect(!last.flags.contains(.maskCommand) && !last.flags.contains(.maskShift), "modificador ficou preso")
        #expect(!poster.posted.contains { $0.keyCode == 0x01 }, "a tecla não deve ser postada após cancelar")
    }

    @Test func aposResetarOAtuadorVoltaAExecutar() async throws {
        let (a, poster) = make()
        await a.cancelAll()
        await #expect(throws: CancellationError.self) {
            _ = try await a.perform(.mouseMove(to: PixelPoint(x: 1, y: 1)), geometry: geometry)
        }
        #expect(poster.posted.isEmpty)
        await a.resetCancellation()
        _ = try await a.perform(.mouseMove(to: PixelPoint(x: 1, y: 1)), geometry: geometry)
        #expect(poster.posted.count == 1)
    }
}

/// Permite que o closure `pause` do teste alcance o atuador criado depois dele.
final class ActuatorHolder: @unchecked Sendable {
    // @unchecked Sendable: escrito uma vez antes de qualquer uso concorrente (só em testes).
    var actuator: CGEventActuator?
}
