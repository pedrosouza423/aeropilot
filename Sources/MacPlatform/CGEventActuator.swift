import AgentCore
import ApplicationServices
import CoreGraphics
import Foundation

/// Flag de cancelamento atômica. Fica fora do actor para que `cancelAll()` valha na hora,
/// mesmo com o actor ocupado numa sequência de eventos.
final class CancellationFlag: @unchecked Sendable {
    // @unchecked Sendable: todo acesso a `value` passa pelo `lock`.
    private let lock = NSLock()
    private var value = false
    var isSet: Bool { lock.lock(); defer { lock.unlock() }; return value }
    func set(_ v: Bool) { lock.lock(); value = v; lock.unlock() }
}

/// Executa as ações da F0 com CGEvent (spec 05). Membros fora da F0 (`drag`, `mouse_down/up`, `hold_key`, `zoom`)
/// lançam `ActuationError.unsupported` sem postar nada; entram com o T09.
public actor CGEventActuator: InputActuating {
    private let poster: any EventPosting
    private let isTrusted: @Sendable () -> Bool
    private let cursorLocation: @Sendable () -> CGPoint
    private let pause: @Sendable (Duration) async throws -> Void
    private let flag = CancellationFlag()
    private let source: CGEventSource?

    /// Modificadores e botões atualmente pressionados por nós (para soltar em `cancelAll` e em erros).
    private var heldModifiers: [Modifier] = []
    private var heldButtons: [MouseButton: CGPoint] = [:]

    public init(poster: any EventPosting = HIDEventPoster(),
                isTrusted: @escaping @Sendable () -> Bool = { AXIsProcessTrusted() },
                cursorLocation: @escaping @Sendable () -> CGPoint = { CGEvent(source: nil)?.location ?? .zero },
                pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.poster = poster
        self.isTrusted = isTrusted
        self.cursorLocation = cursorLocation
        self.pause = pause
        self.source = EventFactory.makeSource()
    }

    // MARK: InputActuating

    public func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String? {
        guard isTrusted() else { throw ActuationError.permissionDenied }
        try checkCancelled()
        let mapper = CoordinateMapper(geometry: geometry)
        do {
            switch action {
            case .screenshot, .zoom, .drag, .leftMouseDown, .leftMouseUp, .holdKey:
                throw ActuationError.unsupported("\(action)")
            case let .mouseMove(to):
                try post(EventFactory.mouseMove(source: source, to: try cgPoint(to, mapper)))
                return nil
            case let .click(button, count, at, modifiers):
                try await click(button: button, count: count, at: try at.map { try cgPoint($0, mapper) }, modifiers: modifiers)
                return nil
            case let .scroll(direction, amount, at, modifiers):
                try await scroll(direction: direction, amount: amount, at: try at.map { try cgPoint($0, mapper) }, modifiers: modifiers)
                return nil
            case let .type(text):
                try await type(text)
                return nil
            case let .key(chord, repeatCount):
                try await key(chord, repeatCount: repeatCount)
                return nil
            case let .wait(duration):
                try await wait(duration)
                return nil
            case .cursorPosition:
                let loc = cursorLocation()
                let p = mapper.toPixel(ScreenPoint(x: Double(loc.x), y: Double(loc.y)))
                return "[\(p.x), \(p.y)]"
            }
        } catch {
            releaseAll()
            throw error
        }
    }

    /// `nonisolated`: levanta o flag na hora, sem esperar o actor terminar o evento em curso.
    public nonisolated func cancelAll() async {
        raiseCancelFlag()
        await releaseAllIsolated()
    }

    /// Só o flag, síncrono (usado por `cancelAll` e pelos testes).
    nonisolated func raiseCancelFlag() { flag.set(true) }

    public func resetCancellation() async { flag.set(false) }

    private func releaseAllIsolated() { releaseAll() }

    // MARK: Primitivas

    private func checkCancelled() throws {
        if flag.isSet { throw CancellationError() }
    }

    /// Posta um evento, checando o cancelamento antes de CADA post.
    private func post(_ event: CGEvent?) throws {
        try checkCancelled()
        guard let event else { throw ActuationError.eventCreationFailed }
        poster.post(event)
    }

    private func cgPoint(_ p: PixelPoint, _ mapper: CoordinateMapper) throws -> CGPoint {
        do {
            let s = try mapper.toScreen(p)
            return CGPoint(x: s.x, y: s.y)
        } catch {
            throw ActuationError.invalidCoordinate(error)
        }
    }

    private func nap(_ ms: Int) async throws {
        try checkCancelled()
        try await pause(.milliseconds(ms))
        try checkCancelled()
    }

    /// Solta tudo o que este atuador deixou pressionado. Não checa cancelamento (soltar é sempre permitido).
    private func releaseAll() {
        for (button, point) in heldButtons {
            if let e = EventFactory.mouseButton(source: source, button: button, down: false, at: point, clickState: 1, flags: []) {
                poster.post(e)
            }
        }
        heldButtons.removeAll()
        var remaining = heldModifiers
        while let m = remaining.popLast() {
            let still = EventFactory.flags(Set(remaining))
            if let e = EventFactory.key(source: source, keyCode: m.keyCode, down: false, flags: still) { poster.post(e) }
        }
        heldModifiers.removeAll()
    }

    // MARK: Mouse

    private func click(button: MouseButton, count: Int, at point: CGPoint?, modifiers: Set<Modifier>) async throws {
        let target = point ?? cursorLocation()
        let flags = EventFactory.flags(modifiers)
        if point != nil { try post(EventFactory.mouseMove(source: source, to: target, flags: flags)) }
        for i in 1...max(count, 1) {
            try post(EventFactory.mouseButton(source: source, button: button, down: true, at: target, clickState: i, flags: flags))
            heldButtons[button] = target
            try post(EventFactory.mouseButton(source: source, button: button, down: false, at: target, clickState: i, flags: flags))
            heldButtons[button] = nil
            if i < count { try await nap(30) }
        }
    }

    private func scroll(direction: ScrollDirection, amount: Int, at point: CGPoint?, modifiers: Set<Modifier>) async throws {
        if let point { try post(EventFactory.mouseMove(source: source, to: point, flags: EventFactory.flags(modifiers))) }
        let (dy, dx): (Int32, Int32)
        switch direction {
        case .up: (dy, dx) = (1, 0)
        case .down: (dy, dx) = (-1, 0)
        case .left: (dy, dx) = (0, 1)
        case .right: (dy, dx) = (0, -1)
        }
        for i in 0..<max(amount, 0) {
            let e = EventFactory.scroll(source: source, dy: dy, dx: dx)
            e?.flags = EventFactory.flags(modifiers)
            try post(e)
            if i < amount - 1 { try await nap(10) }
        }
    }

    // MARK: Teclado

    private func type(_ text: String) async throws {
        let segments = EventFactory.typeSegments(text)
        for (i, segment) in segments.enumerated() {
            switch segment {
            case let .text(units):
                try post(EventFactory.unicode(source: source, units: units, down: true))
                try post(EventFactory.unicode(source: source, units: units, down: false))
            case .returnKey:
                try post(EventFactory.key(source: source, keyCode: 0x24, down: true, flags: []))
                try post(EventFactory.key(source: source, keyCode: 0x24, down: false, flags: []))
            case .tab:
                try post(EventFactory.key(source: source, keyCode: 0x30, down: true, flags: []))
                try post(EventFactory.key(source: source, keyCode: 0x30, down: false, flags: []))
            }
            if i < segments.count - 1 { try await nap(8) }
        }
    }

    private func key(_ chord: KeyChord, repeatCount: Int) async throws {
        let mods = EventFactory.ordered(chord.modifiers)
        let times = max(repeatCount, 1)
        for r in 0..<times {
            var flags = CGEventFlags()
            for m in mods {
                flags.insert(EventFactory.flag(m))
                try post(EventFactory.key(source: source, keyCode: m.keyCode, down: true, flags: flags))
                heldModifiers.append(m)
            }
            if let k = chord.key {
                try post(EventFactory.key(source: source, keyCode: k.code, down: true, flags: flags))
                try post(EventFactory.key(source: source, keyCode: k.code, down: false, flags: flags))
            }
            for m in mods.reversed() {
                flags.remove(EventFactory.flag(m))
                try post(EventFactory.key(source: source, keyCode: m.keyCode, down: false, flags: flags))
                heldModifiers.removeAll { $0 == m }
            }
            if r < times - 1 { try await nap(15) }
        }
    }

    private func wait(_ seconds: Double) async throws {
        var remaining = max(seconds, 0)
        while remaining > 0 {
            let slice = min(remaining, 0.05)
            try checkCancelled()
            try await pause(.milliseconds(Int(slice * 1000)))
            remaining -= slice
        }
        try checkCancelled()
    }
}
