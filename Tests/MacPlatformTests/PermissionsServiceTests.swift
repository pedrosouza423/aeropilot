import AgentCore
import Testing
@testable import MacPlatform

/// Só a lógica pura e as URLs: nenhuma consulta ao TCC real nem diálogo do sistema.
struct PermissionsServiceTests {
    @Test func gravacaoConcedidaDepoisDoInicioPedeReinicio() {
        #expect(PermissionsService.screenStatus(grantedAtLaunch: true, grantedNow: true) == .granted)
        #expect(PermissionsService.screenStatus(grantedAtLaunch: false, grantedNow: true) == .requiresRestart)
        #expect(PermissionsService.screenStatus(grantedAtLaunch: false, grantedNow: false) == .denied)
        #expect(PermissionsService.screenStatus(grantedAtLaunch: true, grantedNow: false) == .denied)
    }

    @Test func deepLinksDosAjustes() {
        let base = "x-apple.systempreferences:com.apple.preference.security?"
        #expect(PermissionsService.settingsURL(for: .accessibility)?.absoluteString == base + "Privacy_Accessibility")
        #expect(PermissionsService.settingsURL(for: .screenRecording)?.absoluteString == base + "Privacy_ScreenCapture")
        #expect(PermissionsService.settingsURL(for: .microphone)?.absoluteString == base + "Privacy_Microphone")
        #expect(PermissionsService.settingsURL(for: .speechRecognition)?.absoluteString == base + "Privacy_SpeechRecognition")
    }
}
