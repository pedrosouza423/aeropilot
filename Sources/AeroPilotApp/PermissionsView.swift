import AgentCore
import MacPlatform
import SwiftUI

/// Estado das permissões, atualizado a cada 1 s SÓ enquanto a view está na tela (T07: sem polling com a UI fechada).
@MainActor
final class PermissionsModel: ObservableObject {
    @Published private(set) var state: PermissionState
    private let service: any PermissionsProviding
    private var timer: Timer?

    init(service: any PermissionsProviding) {
        self.service = service
        self.state = service.currentState()
    }

    var isPolling: Bool { timer != nil }

    func start() {
        refresh()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() { state = service.currentState() }

    func request(_ kind: PermissionKind) {
        Task {
            await service.request(kind)
            refresh()
        }
    }

    func openSettings(_ kind: PermissionKind) { service.openSettings(for: kind) }
}

struct PermissionsView: View {
    @StateObject var model: PermissionsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Permissões").font(.headline)
            ForEach(PermissionKind.allCases, id: \.self) { kind in
                row(kind)
            }
            if model.state.needsRestart {
                Text("A Gravação de Tela só vale depois de reiniciar o AeroPilot.")
                    .font(.caption).foregroundStyle(.orange)
            } else if model.state.isReadyForAgent {
                Text("Pronto: Acessibilidade e Gravação de Tela concedidas.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Faltam permissões obrigatórias; o agente não começa sem elas.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    private func row(_ kind: PermissionKind) -> some View {
        let status = model.state.status(kind)
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(kind.title)\(kind.requiredForAgent ? "" : " (voz)")").font(.callout)
                Text(label(status)).font(.caption).foregroundStyle(color(status))
            }
            Spacer()
            if status != .granted {
                // Microfone e Fala só são pedidos no 1º uso da voz (F0.6); aqui só se abrem os Ajustes.
                if kind.requiredForAgent && status != .requiresRestart {
                    Button("Pedir") { model.request(kind) }
                }
                Button("Abrir Ajustes") { model.openSettings(kind) }
            }
        }
    }

    private func label(_ s: PermissionStatus) -> String {
        switch s {
        case .granted: return "Concedida"
        case .denied: return "Não concedida"
        case .notDetermined: return "Ainda não solicitada"
        case .requiresRestart: return "Concedida: reinicie o AeroPilot"
        }
    }

    private func color(_ s: PermissionStatus) -> Color {
        switch s {
        case .granted: return .green
        case .requiresRestart: return .orange
        default: return .secondary
        }
    }
}
