import Testing
@testable import AgentCore

struct PermissionStateTests {
    private func state(_ a: PermissionStatus, _ s: PermissionStatus,
                       _ m: PermissionStatus = .notDetermined, _ f: PermissionStatus = .notDetermined) -> PermissionState {
        PermissionState(statuses: [.accessibility: a, .screenRecording: s, .microphone: m, .speechRecognition: f])
    }

    @Test func prontoExigeAcessibilidadeEGravacaoConcedidas() {
        #expect(state(.granted, .granted).isReadyForAgent)
        #expect(!state(.denied, .granted).isReadyForAgent)
        #expect(!state(.granted, .denied).isReadyForAgent)
        #expect(!state(.notDetermined, .notDetermined).isReadyForAgent)
    }

    @Test func requiresRestartNaoEstaPronto() {
        let s = state(.granted, .requiresRestart)
        #expect(!s.isReadyForAgent)
        #expect(s.needsRestart)
        #expect(s.missingForAgent == [.screenRecording])
    }

    @Test func vozNaoBloqueiaOAgente() {
        #expect(state(.granted, .granted, .denied, .denied).isReadyForAgent)
        #expect(state(.denied, .denied).missingForAgent == [.accessibility, .screenRecording])
    }

    @Test func permissaoAusenteContaComoNaoDeterminada() {
        #expect(PermissionState(statuses: [:]).status(.accessibility) == .notDetermined)
        #expect(!PermissionState(statuses: [:]).isReadyForAgent)
    }
}
