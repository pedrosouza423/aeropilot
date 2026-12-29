import Foundation
import Testing
@testable import AgentCore

struct FakeForeground: ForegroundAppProviding {
    var app: AppIdentity?
    func frontmostApp() -> AppIdentity? { app }
}

/// Atuador que só conta chamadas (nada é executado).
actor CountingActuator: InputActuating {
    private(set) var performed = 0
    private(set) var cancelled = 0
    func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String? { performed += 1; return "OK" }
    func cancelAll() async { cancelled += 1 }
    func resetCancellation() async {}
}

let testGeometry = DisplayGeometry(displayID: 1, originPt: ScreenPoint(x: 0, y: 0),
                                   sizePt: PointSize(width: 1536, height: 960),
                                   imageSize: PixelSize(width: 1389, height: 868))

struct BlockedAppsTests {
    @Test func listaPadraoBloqueiaChavesESenhas() {
        let list = BlockedAppList.standard
        #expect(list.isBlocked(AppIdentity(bundleID: "com.apple.keychainaccess", name: "Acesso às Chaves")))
        #expect(list.isBlocked(AppIdentity(bundleID: "com.apple.Passwords", name: "Senhas")))
        #expect(list.isBlocked(AppIdentity(bundleID: "com.1password.1password", name: "1Password")))
        #expect(list.isBlocked(AppIdentity(bundleID: "com.bitwarden.desktop", name: "Bitwarden")))
        #expect(list.isBlocked(AppIdentity(bundleID: "dev.aeropilot.app", name: "AeroPilot")))
    }

    @Test func appsComunsNaoSaoBloqueados() {
        let list = BlockedAppList.standard
        #expect(!list.isBlocked(AppIdentity(bundleID: "com.apple.TextEdit", name: "TextEdit")))
        #expect(!list.isBlocked(AppIdentity(bundleID: "com.apple.finder", name: "Finder")))
        #expect(!list.isBlocked(AppIdentity(bundleID: nil, name: "Calculadora")))
    }

    @Test func casaPorNomeSemDistinguirMaiusculasQuandoFaltaBundleID() {
        let list = BlockedAppList.standard
        #expect(list.isBlocked(AppIdentity(bundleID: nil, name: "acesso às chaves")))
        #expect(list.isBlocked(AppIdentity(bundleID: "COM.APPLE.KEYCHAINACCESS", name: "x")))
    }

    @Test func guardSemAppEmPrimeiroPlanoNaoBloqueia() {
        #expect(BlockedAppGuard(foreground: FakeForeground(app: nil)).blockedForegroundName() == nil)
    }

    @Test func atuadorProtegidoNaoExecutaComAppBloqueado() async throws {
        let base = CountingActuator()
        let fg = FakeForeground(app: AppIdentity(bundleID: "com.apple.keychainaccess", name: "Acesso às Chaves"))
        let guarded = BlockedAppGuardedActuator(wrapping: base, guard: BlockedAppGuard(foreground: fg))
        await #expect(throws: ActuationError.blockedApp(name: "Acesso às Chaves")) {
            _ = try await guarded.perform(.cursorPosition, geometry: testGeometry)
        }
        #expect(await base.performed == 0)
    }

    @Test func atuadorProtegidoExecutaComAppNormalEPararSempreFunciona() async throws {
        let base = CountingActuator()
        let normal = FakeForeground(app: AppIdentity(bundleID: "com.apple.TextEdit", name: "TextEdit"))
        let guarded = BlockedAppGuardedActuator(wrapping: base, guard: BlockedAppGuard(foreground: normal))
        #expect(try await guarded.perform(.cursorPosition, geometry: testGeometry) == "OK")
        #expect(await base.performed == 1)

        let blocked = FakeForeground(app: AppIdentity(bundleID: "com.apple.Passwords", name: "Senhas"))
        let g2 = BlockedAppGuardedActuator(wrapping: base, guard: BlockedAppGuard(foreground: blocked))
        await g2.cancelAll()
        #expect(await base.cancelled == 1)
    }
}
