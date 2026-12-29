import AgentCore
import Foundation
import MacPlatform
import SwiftUI

/// Verificação MANUAL da F0.4 (captura, apps bloqueados, atuador). Nada aqui roda sozinho.
/// - "Capturar em 5 s": dá tempo de trocar para outro app (o AeroPilot em primeiro plano é bloqueado por regra).
/// - `AEROPILOT_DEBUG_SAVE_SCREENSHOT=1`: grava a última captura em `~/AeroPilotSandbox/ultima-captura.jpg` para você inspecionar.
/// - `AEROPILOT_REAL_INPUT_TEST=1`: mostra o botão que POSTA eventos reais (move o cursor), com a Acessibilidade.
struct DiagnosticsView: View {
    private let capturer = ScreenCaptureKitCapturer(appGuard: BlockedAppGuard(foreground: NSWorkspaceForegroundApp()))
    private let realActuator = BlockedAppGuardedActuator(
        wrapping: CGEventActuator(), guard: BlockedAppGuard(foreground: NSWorkspaceForegroundApp()))
    private let saveScreenshots = ProcessInfo.processInfo.environment["AEROPILOT_DEBUG_SAVE_SCREENSHOT"] == "1"
    private let realInputEnabled = ProcessInfo.processInfo.environment["AEROPILOT_REAL_INPUT_TEST"] == "1"

    @State private var output = ""
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Diagnóstico (F0.4)").font(.headline)
            HStack {
                Button("Capturar em 5 s") { captureAfterDelay() }.disabled(busy)
                Button("Atuador dry-run") { dryRun() }.disabled(busy)
            }
            if realInputEnabled {
                Button("Teste REAL do atuador (move o cursor)") { realMove() }.disabled(busy)
            }
            if !output.isEmpty {
                Text(output).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
        }
    }

    private func captureAfterDelay() {
        busy = true
        output = "Troque para outro app: capturando em 5 s…"
        Task {
            try? await Task.sleep(for: .seconds(5))
            let front = NSWorkspaceForegroundApp().frontmostApp()?.name ?? "?"
            do {
                let shot = try await capturer.capture()
                let size = shot.geometry.imageSize
                var text = "Capturado (app em primeiro plano: \(front)): \(size.width)×\(size.height) px, \(shot.data.count / 1024) KB."
                if saveScreenshots { text += " " + save(shot.data) }
                output = text
            } catch let e as PerceptionError {
                output = "Sem captura (app em primeiro plano: \(front)): \(e.message)"
            } catch {
                output = "Erro: \(error.localizedDescription)"
            }
            busy = false
        }
    }

    private func save(_ data: Data) -> String {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("AeroPilotSandbox")
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try data.write(to: dir.appendingPathComponent("ultima-captura.jpg"))
            return "Salva em ~/AeroPilotSandbox/ultima-captura.jpg."
        } catch {
            return "Não foi possível salvar: \(error.localizedDescription)"
        }
    }

    private func dryRun() {
        busy = true
        Task {
            let a = DryRunActuator()
            let g = DisplayGeometry(displayID: 0, originPt: ScreenPoint(x: 0, y: 0),
                                    sizePt: PointSize(width: 1536, height: 960), imageSize: PixelSize(width: 1389, height: 868))
            _ = try? await a.perform(.click(button: .left, count: 1, at: PixelPoint(x: 100, y: 200), modifiers: []), geometry: g)
            _ = try? await a.perform(.type(text: "Olá do AeroPilot"), geometry: g)
            let cursor = (try? await a.perform(.cursorPosition, geometry: g)) ?? nil
            let n = await a.recorded.count
            output = "Dry-run: \(n) ações registradas, cursor virtual \(cursor ?? "?"). Nada foi enviado ao sistema."
            busy = false
        }
    }

    private func realMove() {
        busy = true
        Task {
            let bounds = CGDisplayBounds(CGMainDisplayID())
            let g = DisplayGeometry(displayID: 0, originPt: ScreenPoint(x: 0, y: 0),
                                    sizePt: PointSize(width: bounds.width, height: bounds.height),
                                    imageSize: PixelSize(width: 1000, height: 1000))
            do {
                _ = try await realActuator.perform(.mouseMove(to: PixelPoint(x: 500, y: 500)), geometry: g)
                let pos = try await realActuator.perform(.cursorPosition, geometry: g)
                output = "Cursor movido para o centro; cursor_position (grade 1000×1000) = \(pos ?? "?")."
            } catch let e as ActuationError {
                output = "Atuador: \(e.message)"
            } catch {
                output = "Erro: \(error.localizedDescription)"
            }
            busy = false
        }
    }
}
