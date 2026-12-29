import Foundation

public enum PermissionKind: String, CaseIterable, Sendable {
    case accessibility, screenRecording, microphone, speechRecognition

    public var title: String {
        switch self {
        case .accessibility: return "Acessibilidade"
        case .screenRecording: return "Gravação de Tela"
        case .microphone: return "Microfone"
        case .speechRecognition: return "Reconhecimento de Fala"
        }
    }

    /// Para que o AeroPilot usa a permissão (texto da UI).
    public var purpose: String {
        switch self {
        case .accessibility: return "Executar cliques e digitação."
        case .screenRecording: return "Ver a tela para decidir as ações."
        case .microphone: return "Ouvir o pedido falado (só ao segurar o atalho)."
        case .speechRecognition: return "Transcrever o pedido falado."
        }
    }

    /// Obrigatória para o agente agir (a voz é opcional).
    public var requiredForAgent: Bool { self == .accessibility || self == .screenRecording }
}

public enum PermissionStatus: Equatable, Sendable {
    case granted, denied, notDetermined
    /// Concedida depois que o app abriu: a Gravação de Tela só vale após reiniciar.
    case requiresRestart
}

/// Agregação pura do estado das permissões (T07: "pronto" exige Acessibilidade e Gravação concedidas, sem reinício).
public struct PermissionState: Equatable, Sendable {
    public var statuses: [PermissionKind: PermissionStatus]

    public init(statuses: [PermissionKind: PermissionStatus]) { self.statuses = statuses }

    public func status(_ kind: PermissionKind) -> PermissionStatus { statuses[kind] ?? .notDetermined }

    public var needsRestart: Bool { statuses.values.contains(.requiresRestart) }

    /// Permissões obrigatórias que ainda não estão `granted` (inclui as que pedem reinício).
    public var missingForAgent: [PermissionKind] {
        PermissionKind.allCases.filter { $0.requiredForAgent && status($0) != .granted }
    }

    public var isReadyForAgent: Bool { missingForAgent.isEmpty && !needsRestart }
}

public protocol PermissionsProviding: Sendable {
    func status(for kind: PermissionKind) -> PermissionStatus
    /// Pede a permissão ao sistema (pode mostrar o diálogo do macOS). Microfone e Fala só no 1º uso da voz.
    func request(_ kind: PermissionKind) async
    func openSettings(for kind: PermissionKind)
}

extension PermissionsProviding {
    public func currentState() -> PermissionState {
        PermissionState(statuses: Dictionary(uniqueKeysWithValues: PermissionKind.allCases.map { ($0, status(for: $0)) }))
    }
}
