import Foundation

public struct AppIdentity: Equatable, Sendable, Codable {
    public var bundleID: String?
    public var name: String
    public var pid: Int32?
    public init(bundleID: String?, name: String, pid: Int32? = nil) {
        self.bundleID = bundleID
        self.name = name
        self.pid = pid
    }
}

/// Casa por bundle ID (preferido) ou por nome, sem distinção de maiúsculas (spec 07).
public struct AppMatcher: Equatable, Sendable, Codable {
    public var bundleID: String?
    public var name: String?
    public init(bundleID: String? = nil, name: String? = nil) {
        self.bundleID = bundleID
        self.name = name
    }

    public func matches(_ app: AppIdentity) -> Bool {
        if let id = bundleID, let other = app.bundleID, id.caseInsensitiveCompare(other) == .orderedSame { return true }
        if let n = name, n.caseInsensitiveCompare(app.name) == .orderedSame { return true }
        return false
    }
}

/// Lista de apps bloqueados (D5): sem captura e sem ação. Padrão da spec 07; editável só no T18.
public struct BlockedAppList: Equatable, Sendable {
    public var matchers: [AppMatcher]
    public init(_ matchers: [AppMatcher]) { self.matchers = matchers }

    public static let standard = BlockedAppList([
        AppMatcher(bundleID: "com.apple.keychainaccess", name: "Acesso às Chaves"),
        AppMatcher(bundleID: "com.apple.Passwords", name: "Senhas"),
        AppMatcher(bundleID: "com.1password.1password", name: "1Password"),
        AppMatcher(bundleID: "com.bitwarden.desktop", name: "Bitwarden"),
        AppMatcher(bundleID: "dev.aeropilot.app", name: "AeroPilot"),
    ])

    public func isBlocked(_ app: AppIdentity) -> Bool { matchers.contains { $0.matches(app) } }
}

/// App em primeiro plano (NSWorkspace no MacPlatform; fake nos testes).
public protocol ForegroundAppProviding: Sendable {
    func frontmostApp() -> AppIdentity?
}

/// Verificação compartilhada por captura e atuação. Só o app em primeiro plano é consultado:
/// o app sob o alvo (`appUnderTarget`) entra com o ContextProvider (T14).
public struct BlockedAppGuard: Sendable {
    public let list: BlockedAppList
    public let foreground: any ForegroundAppProviding

    public init(list: BlockedAppList = .standard, foreground: any ForegroundAppProviding) {
        self.list = list
        self.foreground = foreground
    }

    /// Nome do app bloqueado em primeiro plano, ou nil.
    public func blockedForegroundName() -> String? {
        guard let app = foreground.frontmostApp(), list.isBlocked(app) else { return nil }
        return app.name
    }
}

/// Decorador: nenhuma ação chega ao atuador com um app bloqueado em primeiro plano.
/// `cancelAll` e `resetCancellation` passam direto (parar nunca é bloqueado).
public struct BlockedAppGuardedActuator: InputActuating {
    private let base: any InputActuating
    private let appGuard: BlockedAppGuard

    public init(wrapping base: any InputActuating, guard appGuard: BlockedAppGuard) {
        self.base = base
        self.appGuard = appGuard
    }

    public func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String? {
        if let name = appGuard.blockedForegroundName() { throw ActuationError.blockedApp(name: name) }
        return try await base.perform(action, geometry: geometry)
    }

    public func cancelAll() async { await base.cancelAll() }
    public func resetCancellation() async { await base.resetCancellation() }
}
