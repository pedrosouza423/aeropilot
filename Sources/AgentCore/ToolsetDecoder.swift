import Foundation

public enum ToolInputError: Error, Equatable, Sendable {
    /// Membro válido da API que esta versão não executa (ou nome desconhecido).
    case unsupportedMember(String)
    /// Entrada fora do contrato; a mensagem é legível e vai ao modelo como `is_error`.
    case invalid(String)

    public var message: String {
        switch self {
        case .unsupportedMember: return "Ação não suportada nesta versão."
        case let .invalid(m): return m
        }
    }
}

extension ToolInputError: LocalizedError {
    public var errorDescription: String? { message }
}

/// Converte um `tool_use` do toolset (spec 04, "Mapeamento de membros") em `InputAction`.
/// F0: só os 10 membros suportados; os demais viram `.unsupportedMember`.
public enum ToolsetDecoder {
    public static let supportedMembers: Set<String> = [
        "screenshot", "left_click", "right_click", "double_click", "mouse_move",
        "type", "key", "scroll", "wait", "cursor_position",
    ]

    public static let maxRepeat = 100
    public static let maxDuration = 300.0
    /// Limite de `scroll_amount` por ação (1 evento por unidade; spec 05). Decisão da F0.3.
    public static let maxScrollAmount = 100

    public static func decode(name: String, input: JSONValue) throws(ToolInputError) -> InputAction {
        guard supportedMembers.contains(name) else { throw .unsupportedMember(name) }
        switch name {
        case "screenshot": return .screenshot
        case "cursor_position": return .cursorPosition
        case "left_click": return try click(.left, 1, input)
        case "right_click": return try click(.right, 1, input)
        case "double_click": return try click(.left, 2, input)
        case "mouse_move":
            guard let p = try point(input, "coordinate") else { throw .invalid("Falta `coordinate` ([x, y]).") }
            return .mouseMove(to: p)
        case "type":
            guard case let .string(text)? = input["text"] else { throw .invalid("Falta `text` (texto a digitar).") }
            return .type(text: text)
        case "key":
            guard case let .string(text)? = input["text"] else { throw .invalid("Falta `text` (atalho, ex.: \"super+s\").") }
            let chord = try chord(text)
            guard chord.key != nil else { throw .invalid("O atalho precisa de uma tecla além dos modificadores.") }
            let n = try optionalInt(input, "repeat") ?? 1
            guard (1...maxRepeat).contains(n) else { throw .invalid("`repeat` deve estar entre 1 e \(maxRepeat).") }
            return .key(chord, repeat: n)
        case "scroll":
            guard case let .string(dir)? = input["scroll_direction"], let d = ScrollDirection(rawValue: dir) else {
                throw .invalid("`scroll_direction` deve ser up, down, left ou right.")
            }
            guard let amount = try optionalInt(input, "scroll_amount") else { throw .invalid("Falta `scroll_amount`.") }
            guard (1...maxScrollAmount).contains(amount) else {
                throw .invalid("`scroll_amount` deve estar entre 1 e \(maxScrollAmount).")
            }
            return .scroll(direction: d, amount: amount, at: try point(input, "coordinate"), modifiers: try modifiers(input))
        case "wait":
            guard case let .number(d)? = input["duration"], d.isFinite else { throw .invalid("Falta `duration` (segundos).") }
            guard d >= 0, d <= maxDuration else { throw .invalid("`duration` deve estar entre 0 e \(Int(maxDuration)) segundos.") }
            return .wait(duration: d)
        default:
            throw .unsupportedMember(name)
        }
    }

    // MARK: Auxiliares

    private static func click(_ button: MouseButton, _ count: Int, _ input: JSONValue) throws(ToolInputError) -> InputAction {
        .click(button: button, count: count, at: try point(input, "coordinate"), modifiers: try modifiers(input))
    }

    /// `[x, y]` com inteiros; ausente ou `null` → nil.
    private static func point(_ input: JSONValue, _ key: String) throws(ToolInputError) -> PixelPoint? {
        guard let v = input[key], v != .null else { return nil }
        guard case let .array(a) = v, a.count == 2, let x = integer(a[0]), let y = integer(a[1]) else {
            throw .invalid("`\(key)` deve ser [x, y] com números inteiros.")
        }
        return PixelPoint(x: x, y: y)
    }

    private static func optionalInt(_ input: JSONValue, _ key: String) throws(ToolInputError) -> Int? {
        guard let v = input[key], v != .null else { return nil }
        guard let i = integer(v) else { throw .invalid("`\(key)` deve ser um número inteiro.") }
        return i
    }

    private static func integer(_ v: JSONValue) -> Int? {
        guard case let .number(d) = v, d.isFinite, d == d.rounded(), abs(d) < 1e9 else { return nil }
        return Int(d)
    }

    private static func modifiers(_ input: JSONValue) throws(ToolInputError) -> Set<Modifier> {
        guard let v = input["text"], v != .null else { return [] }
        guard case let .string(s) = v else { throw .invalid("`text` deve ser texto (modificadores, ex.: \"shift\").") }
        do { return try KeySpec.parseModifiers(s) } catch { throw .invalid(error.message) }
    }

    private static func chord(_ text: String) throws(ToolInputError) -> KeyChord {
        do { return try KeySpec.parse(text) } catch { throw .invalid(error.message) }
    }
}
