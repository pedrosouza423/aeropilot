import AgentCore
import CoreGraphics
import Foundation

/// Montagem pura dos `CGEvent` (nada é postado aqui). Spec 05, "Atuação".
public enum EventFactory {
    /// Marca em todo evento sintético (`eventSourceUserData`); o monitor de takeover os ignora.
    public static let syntheticMark: Int64 = 0xAE60
    public static let maxChunkUnits = 20

    public static func makeSource() -> CGEventSource? { CGEventSource(stateID: .privateState) }

    public static func flags(_ modifiers: Set<Modifier>) -> CGEventFlags {
        var f = CGEventFlags()
        for m in modifiers { f.insert(flag(m)) }
        return f
    }

    public static func flag(_ m: Modifier) -> CGEventFlags {
        switch m {
        case .command: return .maskCommand
        case .control: return .maskControl
        case .option: return .maskAlternate
        case .shift: return .maskShift
        case .function: return .maskSecondaryFn
        }
    }

    /// Ordem fixa e determinística para pressionar/soltar modificadores.
    public static func ordered(_ modifiers: Set<Modifier>) -> [Modifier] {
        Modifier.allCases.filter { modifiers.contains($0) }
    }

    private static func mark(_ event: CGEvent?) -> CGEvent? {
        event?.setIntegerValueField(.eventSourceUserData, value: syntheticMark)
        return event
    }

    public static func mouseMove(source: CGEventSource?, to p: CGPoint, flags: CGEventFlags = []) -> CGEvent? {
        let e = mark(CGEvent(mouseEventSource: source, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left))
        e?.flags = flags
        return e
    }

    public static func mouseButton(source: CGEventSource?, button: MouseButton, down: Bool, at p: CGPoint,
                                   clickState: Int, flags: CGEventFlags) -> CGEvent? {
        let (type, cgButton): (CGEventType, CGMouseButton)
        switch (button, down) {
        case (.left, true): (type, cgButton) = (.leftMouseDown, .left)
        case (.left, false): (type, cgButton) = (.leftMouseUp, .left)
        case (.right, true): (type, cgButton) = (.rightMouseDown, .right)
        case (.right, false): (type, cgButton) = (.rightMouseUp, .right)
        case (.middle, true): (type, cgButton) = (.otherMouseDown, .center)
        case (.middle, false): (type, cgButton) = (.otherMouseUp, .center)
        }
        let e = mark(CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: p, mouseButton: cgButton))
        e?.setIntegerValueField(.mouseEventClickState, value: Int64(clickState))
        e?.flags = flags
        return e
    }

    public static func key(source: CGEventSource?, keyCode: UInt16, down: Bool, flags: CGEventFlags) -> CGEvent? {
        let e = mark(CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(keyCode), keyDown: down))
        e?.flags = flags
        return e
    }

    /// Texto Unicode (até 20 unidades UTF-16) independente do layout de teclado.
    public static func unicode(source: CGEventSource?, units: [UInt16], down: Bool) -> CGEvent? {
        let e = mark(CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down))
        var u = units
        e?.keyboardSetUnicodeString(stringLength: u.count, unicodeString: &u)
        e?.flags = []
        return e
    }

    /// `dy`: positivo rola para cima; `dx`: positivo rola para a esquerda (1 unidade de linha por evento).
    public static func scroll(source: CGEventSource?, dy: Int32, dx: Int32) -> CGEvent? {
        mark(CGEvent(scrollWheelEvent2Source: source, units: .line, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0))
    }

    // MARK: type(text)

    public enum TypeSegment: Equatable, Sendable {
        case text([UInt16])
        case returnKey
        case tab
    }

    /// `\n` → Return, `\t` → Tab; o resto em blocos de até 20 unidades UTF-16 sem partir pares substitutos
    /// (nem clusters de emoji com junções além do limite de unidade: um caractere inteiro nunca é dividido).
    public static func typeSegments(_ text: String) -> [TypeSegment] {
        var segments: [TypeSegment] = []
        var current: [UInt16] = []
        func flush() {
            if !current.isEmpty { segments.append(.text(current)); current = [] }
        }
        for ch in text {
            if ch == "\n" || ch == "\r\n" || ch == "\r" {
                flush(); segments.append(.returnKey)
            } else if ch == "\t" {
                flush(); segments.append(.tab)
            } else {
                let units = Array(String(ch).utf16)
                if current.count + units.count > maxChunkUnits { flush() }
                if units.count > maxChunkUnits {
                    // Cluster maior que o bloco (ex.: emoji com várias junções): divide em pares íntegros.
                    var i = 0
                    while i < units.count {
                        var end = min(i + maxChunkUnits, units.count)
                        if end < units.count, UTF16.isLeadSurrogate(units[end - 1]) { end -= 1 }
                        segments.append(.text(Array(units[i..<end])))
                        i = end
                    }
                } else {
                    current.append(contentsOf: units)
                }
            }
        }
        flush()
        return segments
    }
}
