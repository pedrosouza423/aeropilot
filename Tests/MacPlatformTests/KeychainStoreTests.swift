import Foundation
import Testing
@testable import MacPlatform

struct KeychainStoreTests {
    @Test func mascaraMostraSoOsQuatroUltimos() {
        #expect(KeychainStore.mask("sk-ant-api03-SEGREDO1234") == "…1234")
        #expect(KeychainStore.mask("curta") == "…")
    }

    @Test func descricaoNuncaTemAChave() {
        let s = KeychainStore()
        #expect(!"\(s)".contains("sk-ant"))
        #expect(s.service == "dev.aeropilot.app" && s.account == "anthropic-api-key")
    }

    /// Usa o Keychain real (pode pedir senha): só com AEROPILOT_KEYCHAIN_TEST=1, em um item de teste separado.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AEROPILOT_KEYCHAIN_TEST"] == "1"))
    func salvarLerAtualizarApagar() throws {
        let store = KeychainStore(service: "dev.aeropilot.app.test", account: "teste-\(UUID().uuidString)")
        defer { try? store.delete() }
        #expect(try store.read() == nil)
        try store.save("chave-um-1111")
        #expect(try store.read() == "chave-um-1111")
        try store.save("chave-dois-2222")
        #expect(try store.apiKey() == "chave-dois-2222")
        #expect(try store.maskedKey() == "…2222")
        try store.delete()
        #expect(try store.read() == nil)
        try store.delete() // idempotente
    }
}
