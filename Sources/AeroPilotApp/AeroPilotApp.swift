import SwiftUI

@main
struct AeroPilotApp: App {
    var body: some Scene {
        MenuBarExtra("AeroPilot", systemImage: "airplane") {
            APIKeyView()
        }
        .menuBarExtraStyle(.window)
    }
}
