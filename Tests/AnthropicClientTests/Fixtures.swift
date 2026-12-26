import AgentCore
import AnthropicClient
import Foundation

enum Fixtures {
    /// `Tests/Fixtures`, relativo a este arquivo (sem recursos do SwiftPM).
    static let directory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Fixtures")

    static func data(_ name: String) throws -> Data {
        try Data(contentsOf: directory.appendingPathComponent(name))
    }

    /// JSON da fixture sem o campo `_comment`.
    static func json(_ name: String) throws -> JSONValue {
        let v = try JSONDecoder().decode(JSONValue.self, from: data(name))
        guard case var .object(o) = v else { return v }
        o["_comment"] = nil
        return .object(o)
    }

    /// Dados da fixture sem `_comment`, prontos para decodificar como resposta.
    static func dataWithoutComment(_ name: String) throws -> Data {
        try WireCoding.makeEncoder().encode(json(name))
    }

    static func string(_ value: some Encodable) throws -> String {
        String(decoding: try WireCoding.makeEncoder().encode(value), as: UTF8.self)
    }
}
