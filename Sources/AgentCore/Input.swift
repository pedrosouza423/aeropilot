import Foundation

public enum Modifier: String, Sendable, CaseIterable {
    case shift, control, option, command, function

    /// Keycode usado para pressionar/soltar o modificador (spec 05, tabela KeySpec).
    public var keyCode: UInt16 {
        switch self {
        case .command: return 0x37
        case .control: return 0x3B
        case .option: return 0x3A
        case .shift: return 0x38
        case .function: return 0x3F
        }
    }
}

public enum ScrollDirection: String, Sendable, Codable { case up, down, left, right }

public enum MouseButton: Sendable { case left, right, middle }

/// Tecla física (keycode posicional ANSI) com o nome canônico usado na normalização.
public struct KeyCode: Equatable, Sendable {
    public var code: UInt16
    public var name: String
    public init(code: UInt16, name: String) { self.code = code; self.name = name }
}

/// Acorde de teclado: uma tecla opcional (nil = só modificadores) e os modificadores.
public struct KeyChord: Equatable, Sendable {
    public var key: KeyCode?
    public var modifiers: Set<Modifier>
    public init(key: KeyCode?, modifiers: Set<Modifier>) { self.key = key; self.modifiers = modifiers }
}

/// Ações de entrada que o app sabe executar (spec 04).
public enum InputAction: Equatable, Sendable {
    case screenshot
    case zoom(region: PixelRect)
    case click(button: MouseButton, count: Int, at: PixelPoint?, modifiers: Set<Modifier>)
    case drag(from: PixelPoint, to: PixelPoint, modifiers: Set<Modifier>)
    case mouseMove(to: PixelPoint)
    case leftMouseDown
    case leftMouseUp
    case cursorPosition
    case scroll(direction: ScrollDirection, amount: Int, at: PixelPoint?, modifiers: Set<Modifier>)
    case type(text: String)
    case key(KeyChord, repeat: Int)
    case holdKey(KeyChord, duration: Double)
    case wait(duration: Double)
}
