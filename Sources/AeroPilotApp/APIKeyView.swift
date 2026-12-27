import MacPlatform
import SwiftUI

/// Campo da API key no painel. A chave vai direto ao Keychain e nunca é exibida de volta (só `…abcd`).
struct APIKeyView: View {
    private let store = KeychainStore()
    @State private var input = ""
    @State private var saved: String?
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("API key da Anthropic").font(.headline)
            if let saved {
                Text("Chave salva no Keychain: \(saved)").font(.callout)
            } else {
                Text("Nenhuma chave salva.").font(.callout).foregroundStyle(.secondary)
            }
            SecureField("Cole a chave (sk-ant-…)", text: $input)
                .textFieldStyle(.roundedBorder)
            HStack {
                Button("Salvar") { save() }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Remover") { remove() }.disabled(saved == nil)
            }
            if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
            Divider()
            Button("Sair") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
        }
        .padding(12)
        .frame(width: 320)
        .onAppear(perform: refresh)
    }

    private func refresh() {
        saved = (try? store.maskedKey()) ?? nil
    }

    private func save() {
        do {
            try store.save(input.trimmingCharacters(in: .whitespacesAndNewlines))
            input = ""
            message = "Chave salva."
        } catch {
            message = error.localizedDescription
        }
        refresh()
    }

    private func remove() {
        do {
            try store.delete()
            message = "Chave removida."
        } catch {
            message = error.localizedDescription
        }
        refresh()
    }
}
