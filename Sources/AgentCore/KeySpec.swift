import Foundation

public enum KeySpecError: Error, Equatable, Sendable {
    case empty
    case unknownKey(String)
    case multipleKeys(String, String)
    case notAModifier(String)

    /// Texto em pt-BR para o `tool_result` de erro.
    public var message: String {
        switch self {
        case .empty: return "Atalho vazio."
        case let .unknownKey(t): return "Tecla desconhecida: \"\(t)\"."
        case let .multipleKeys(a, b): return "O atalho tem mais de uma tecla (\"\(a)\" e \"\(b)\")."
        case let .notAModifier(t): return "\"\(t)\" não é um modificador (use shift, ctrl, alt, super ou fn)."
        }
    }
}

extension KeySpecError: LocalizedError {
    public var errorDescription: String? { message }
}

/// Parser de acordes no estilo `ctrl+s`, `super+shift+T`, `Return` (spec 05, "Tabela KeySpec").
public enum KeySpec {
    public static func parse(_ spec: String) throws(KeySpecError) -> KeyChord {
        let trimmed = spec.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .empty }

        var modifiers = Set<Modifier>()
        var key: KeyCode?
        var keyToken = ""
        for raw in trimmed.split(separator: "+", omittingEmptySubsequences: false) {
            let token = raw.trimmingCharacters(in: .whitespaces)
            let lower = token.lowercased()
            if let m = modifierTokens[lower] {
                modifiers.insert(m)
            } else if let k = keyTokens[lower] {
                if key != nil { throw .multipleKeys(keyToken, token) }
                key = k
                keyToken = token
            } else {
                throw .unknownKey(token)
            }
        }
        return KeyChord(key: key, modifiers: modifiers)
    }

    /// Só modificadores (ex.: `"shift"`, `"ctrl+shift"`), como no campo `text` de cliques e scroll.
    /// Texto vazio = nenhum modificador.
    public static func parseModifiers(_ spec: String) throws(KeySpecError) -> Set<Modifier> {
        if spec.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return [] }
        let chord = try parse(spec)
        if let key = chord.key { throw .notAModifier(key.name) }
        return chord.modifiers
    }

    /// Forma normalizada para comparação: modificadores em ordem fixa
    /// `ctrl+alt+shift+super+fn`, depois o nome canônico da tecla em minúsculas.
    public static func normalize(_ chord: KeyChord) -> String {
        var parts: [String] = []
        let order: [(Modifier, String)] = [
            (.control, "ctrl"), (.option, "alt"), (.shift, "shift"), (.command, "super"), (.function, "fn"),
        ]
        for (m, name) in order where chord.modifiers.contains(m) { parts.append(name) }
        if let key = chord.key { parts.append(key.name) }
        return parts.joined(separator: "+")
    }

    // MARK: Tabelas (spec 05). Chaves em minúsculas.

    private static let modifierTokens: [String: Modifier] = [
        "super": .command, "cmd": .command, "command": .command, "meta": .command, "win": .command,
        "ctrl": .control, "control": .control,
        "alt": .option, "option": .option, "opt": .option,
        "shift": .shift,
        "fn": .function,
    ]

    private static let keyTokens: [String: KeyCode] = buildKeyTokens()

    /// Cada linha: nome canônico (1º) + sinônimos → keycode.
    private static func buildKeyTokens() -> [String: KeyCode] {
        let rows: [(names: [String], code: UInt16)] = [
            (["return", "enter"], 0x24), (["kp_enter"], 0x4C),
            (["tab"], 0x30), (["space"], 0x31),
            (["backspace", "delete"], 0x33),
            (["delete_forward", "kp_delete", "forwarddelete"], 0x75),
            (["escape", "esc"], 0x35),
            (["left"], 0x7B), (["right"], 0x7C), (["down"], 0x7D), (["up"], 0x7E),
            (["home"], 0x73), (["end"], 0x77),
            (["page_up", "prior", "pageup"], 0x74),
            (["page_down", "next", "pagedown"], 0x79),
            (["help", "insert"], 0x72),
            (["caps_lock"], 0x39),
            (["f1"], 0x7A), (["f2"], 0x78), (["f3"], 0x63), (["f4"], 0x76), (["f5"], 0x60), (["f6"], 0x61),
            (["f7"], 0x62), (["f8"], 0x64), (["f9"], 0x65), (["f10"], 0x6D), (["f11"], 0x67), (["f12"], 0x6F),
            (["f13"], 0x69), (["f14"], 0x6B), (["f15"], 0x71), (["f16"], 0x6A),
            (["a"], 0x00), (["b"], 0x0B), (["c"], 0x08), (["d"], 0x02), (["e"], 0x0E), (["f"], 0x03),
            (["g"], 0x05), (["h"], 0x04), (["i"], 0x22), (["j"], 0x26), (["k"], 0x28), (["l"], 0x25),
            (["m"], 0x2E), (["n"], 0x2D), (["o"], 0x1F), (["p"], 0x23), (["q"], 0x0C), (["r"], 0x0F),
            (["s"], 0x01), (["t"], 0x11), (["u"], 0x20), (["v"], 0x09), (["w"], 0x0D), (["x"], 0x07),
            (["y"], 0x10), (["z"], 0x06),
            (["0"], 0x1D), (["1"], 0x12), (["2"], 0x13), (["3"], 0x14), (["4"], 0x15),
            (["5"], 0x17), (["6"], 0x16), (["7"], 0x1A), (["8"], 0x1C), (["9"], 0x19),
            (["minus", "-"], 0x1B), (["equal", "="], 0x18),
            (["bracketleft", "["], 0x21), (["bracketright", "]"], 0x1E),
            (["backslash", "\\"], 0x2A), (["semicolon", ";"], 0x29),
            (["apostrophe", "'"], 0x27), (["grave", "`"], 0x32),
            (["comma", ","], 0x2B), (["period", "."], 0x2F), (["slash", "/"], 0x2C),
        ]
        var table: [String: KeyCode] = [:]
        for row in rows {
            guard let canonical = row.names.first else { continue }
            let key = KeyCode(code: row.code, name: canonical)
            for name in row.names { table[name] = key }
        }
        return table
    }
}
