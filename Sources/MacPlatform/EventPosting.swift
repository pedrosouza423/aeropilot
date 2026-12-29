import CoreGraphics
import Foundation

/// Destino dos eventos. O real posta no HID tap; os testes usam um gravador (nada vai ao sistema).
public protocol EventPosting: Sendable {
    func post(_ event: CGEvent)
}

public struct HIDEventPoster: EventPosting {
    public init() {}
    public func post(_ event: CGEvent) { event.post(tap: .cghidEventTap) }
}
