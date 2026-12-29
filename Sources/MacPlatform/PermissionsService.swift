import AgentCore
import AppKit
import ApplicationServices
import AVFoundation
import CoreGraphics
import Foundation
import Speech

/// Consulta e solicita as 4 permissões e abre os Ajustes do Sistema (spec 07). Sem polling aqui:
/// quem exibe a UI chama `status(for:)` no ritmo que quiser (a UI faz 1 s só enquanto aberta).
public final class PermissionsService: PermissionsProviding, Sendable {
    /// Gravação de Tela no momento em que o app abriu: concedida depois disso só vale após reiniciar.
    private let screenGrantedAtLaunch: Bool

    public init() {
        self.screenGrantedAtLaunch = CGPreflightScreenCaptureAccess()
    }

    public func status(for kind: PermissionKind) -> PermissionStatus {
        switch kind {
        case .accessibility:
            return AXIsProcessTrusted() ? .granted : .denied
        case .screenRecording:
            return Self.screenStatus(grantedAtLaunch: screenGrantedAtLaunch, grantedNow: CGPreflightScreenCaptureAccess())
        case .microphone:
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: return .granted
            case .notDetermined: return .notDetermined
            default: return .denied
            }
        case .speechRecognition:
            switch SFSpeechRecognizer.authorizationStatus() {
            case .authorized: return .granted
            case .notDetermined: return .notDetermined
            default: return .denied
            }
        }
    }

    /// Lógica pura (testável): concedida só depois do início → `requiresRestart`.
    static func screenStatus(grantedAtLaunch: Bool, grantedNow: Bool) -> PermissionStatus {
        guard grantedNow else { return .denied }
        return grantedAtLaunch ? .granted : .requiresRestart
    }

    public func request(_ kind: PermissionKind) async {
        switch kind {
        case .accessibility:
            // Literal de `kAXTrustedCheckOptionPrompt` (a constante global não é concurrency-safe no Swift 6).
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        case .screenRecording:
            _ = CGRequestScreenCaptureAccess()
        case .microphone:
            _ = await AVCaptureDevice.requestAccess(for: .audio)
        case .speechRecognition:
            await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
                SFSpeechRecognizer.requestAuthorization { _ in c.resume() }
            }
        }
    }

    public func openSettings(for kind: PermissionKind) {
        if let url = Self.settingsURL(for: kind) { NSWorkspace.shared.open(url) }
    }

    static func settingsURL(for kind: PermissionKind) -> URL? {
        let pane: String
        switch kind {
        case .accessibility: pane = "Privacy_Accessibility"
        case .screenRecording: pane = "Privacy_ScreenCapture"
        case .microphone: pane = "Privacy_Microphone"
        case .speechRecognition: pane = "Privacy_SpeechRecognition"
        }
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")
    }
}
