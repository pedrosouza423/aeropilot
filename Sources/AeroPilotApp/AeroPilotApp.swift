import SwiftUI

@main
struct AeroPilotApp: App {
    var body: some Scene {
        MenuBarExtra("AeroPilot", systemImage: "airplane") {
            Button("Sair") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
