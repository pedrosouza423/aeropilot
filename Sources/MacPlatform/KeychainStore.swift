import AgentCore
import Foundation
import Security

public enum KeychainError: Error, Equatable, Sendable {
    case unexpectedStatus(Int32)
    case invalidData

    public var message: String {
        switch self {
        case let .unexpectedStatus(s): return "Erro do Keychain (código \(s))."
        case .invalidData: return "O item do Keychain está corrompido."
        }
    }
}

extension KeychainError: LocalizedError {
    public var errorDescription: String? { message }
}

/// API key no Keychain (item de senha genérica, só neste Mac e com o Mac desbloqueado).
/// Nunca imprime a chave: `description` mostra só `…abcd`.
public struct KeychainStore: APIKeyProviding, CustomStringConvertible, CustomDebugStringConvertible {
    public static let defaultService = "dev.aeropilot.app"
    public static let defaultAccount = "anthropic-api-key"

    public let service: String
    public let account: String

    public init(service: String = KeychainStore.defaultService, account: String = KeychainStore.defaultAccount) {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    public func save(_ key: String) throws {
        let data = Data(key.utf8)
        let status = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound else { throw KeychainError.unexpectedStatus(status) }
        var add = baseQuery
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let addStatus = SecItemAdd(add as CFDictionary, nil)
        guard addStatus == errSecSuccess else { throw KeychainError.unexpectedStatus(addStatus) }
    }

    public func apiKey() throws -> String? { try read() }

    public func read() throws -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
        guard let data = result as? Data, let key = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        return key
    }

    public func delete() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    /// `…abcd` (últimos 4 caracteres) ou nil sem chave. Chaves curtas (≤ 8) não revelam nada.
    public static func mask(_ key: String) -> String {
        key.count > 8 ? "…" + key.suffix(4) : "…"
    }

    public func maskedKey() throws -> String? { try read().map(Self.mask) }

    public var description: String { "KeychainStore(\(service)/\(account), chave oculta)" }
    public var debugDescription: String { description }
}
