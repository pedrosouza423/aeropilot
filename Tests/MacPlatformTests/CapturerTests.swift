import AgentCore
import CoreGraphics
import Foundation
import Testing
@testable import MacPlatform

struct FakeForeground: ForegroundAppProviding {
    var app: AppIdentity?
    func frontmostApp() -> AppIdentity? { app }
}

/// Backend sintético: conta chamadas e devolve uma imagem em memória (a tela real nunca é tocada).
final class CountingBackend: DisplayCapturing, @unchecked Sendable {
    // @unchecked Sendable: `calls` só é lido/escrito pelo lock.
    private let lock = NSLock()
    private var _calls = 0
    var calls: Int { lock.lock(); defer { lock.unlock() }; return _calls }
    var onCapture: (@Sendable () -> Void)?

    private func bump() { lock.lock(); _calls += 1; lock.unlock() }

    func captureMainDisplay() async throws -> RawCapture {
        bump()
        onCapture?()
        return RawCapture(image: try syntheticImage(width: 1536, height: 960), displayID: 1,
                          originPt: ScreenPoint(x: 0, y: 0), sizePt: PointSize(width: 1536, height: 960))
    }
}

struct CapturerTests {
    let keychain = FakeForeground(app: AppIdentity(bundleID: "com.apple.keychainaccess", name: "Acesso às Chaves"))
    let textEdit = FakeForeground(app: AppIdentity(bundleID: "com.apple.TextEdit", name: "TextEdit"))

    @Test func acessoAsChavesEmPrimeiroPlanoNaoCapturaNada() async {
        let backend = CountingBackend()
        let cap = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: keychain), backend: backend, hasPermission: { true })
        await #expect(throws: PerceptionError.blockedApp(name: "Acesso às Chaves")) { _ = try await cap.capture() }
        #expect(backend.calls == 0, "nenhuma captura deve ser feita")
    }

    @Test func semPermissaoNaoCaptura() async {
        let backend = CountingBackend()
        let cap = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: textEdit), backend: backend, hasPermission: { false })
        await #expect(throws: PerceptionError.permissionDenied) { _ = try await cap.capture() }
        #expect(backend.calls == 0)
    }

    @Test func appNormalGeraCapturaDe1389x868() async throws {
        let backend = CountingBackend()
        let cap = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: textEdit), backend: backend, hasPermission: { true })
        let shot = try await cap.capture()
        #expect(backend.calls == 1)
        #expect(shot.geometry.imageSize == PixelSize(width: 1389, height: 868))
    }

    @Test func appBloqueadoQueAssumeDuranteACapturaDescartaAImagem() async {
        final class Switchable: ForegroundAppProviding, @unchecked Sendable {
            // @unchecked Sendable: `blocked` só muda por lock.
            private let lock = NSLock()
            private var blocked = false
            func flip() { lock.lock(); blocked = true; lock.unlock() }
            func frontmostApp() -> AppIdentity? {
                lock.lock(); defer { lock.unlock() }
                return blocked ? AppIdentity(bundleID: "com.apple.Passwords", name: "Senhas")
                               : AppIdentity(bundleID: "com.apple.TextEdit", name: "TextEdit")
            }
        }
        let fg = Switchable()
        let backend = CountingBackend()
        backend.onCapture = { fg.flip() }
        let cap = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: fg), backend: backend, hasPermission: { true })
        await #expect(throws: PerceptionError.blockedApp(name: "Senhas")) { _ = try await cap.capture() }
    }

    @Test func zoomAindaNaoEhSuportado() async {
        let cap = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: textEdit), backend: CountingBackend(), hasPermission: { true })
        await #expect(throws: PerceptionError.self) {
            _ = try await cap.zoom(region: PixelRect(x0: 0, y0: 0, x1: 10, y1: 10), in: testGeometry)
        }
    }

    @Test func mensagensEmPortugues() {
        #expect(PerceptionError.blockedApp(name: "Senhas").message.contains("Senhas"))
        #expect(PerceptionError.permissionDenied.message.contains("Gravação de Tela"))
    }
}
