import MacPlatform
import SwiftUI

@main
struct AeroPilotApp: App {
    /// Uma única instância por execução: ela guarda se a Gravação de Tela já estava concedida na abertura.
    private let permissions = PermissionsService()

    var body: some Scene {
        MenuBarExtra("AeroPilot", systemImage: "airplane") {
            VStack(alignment: .leading, spacing: 10) {
                PermissionsView(model: PermissionsModel(service: permissions))
                Divider()
                DiagnosticsView()
                Divider()
                APIKeyView()
            }
            .padding(12)
            .frame(width: 340)
        }
        .menuBarExtraStyle(.window)
    }
}
