import AgentCore
import AppKit

public struct NSWorkspaceForegroundApp: ForegroundAppProviding {
    public init() {}

    public func frontmostApp() -> AppIdentity? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        return AppIdentity(bundleID: app.bundleIdentifier,
                           name: app.localizedName ?? app.bundleIdentifier ?? "App desconhecido",
                           pid: app.processIdentifier)
    }
}
