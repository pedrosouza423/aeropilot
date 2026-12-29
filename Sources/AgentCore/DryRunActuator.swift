import Foundation

/// Atuador que não posta nada: registra as ações e mantém um cursor virtual (spec 05).
public actor DryRunActuator: InputActuating {
    public private(set) var recorded: [InputAction] = []
    private var cursor: PixelPoint?
    private var cancelled = false

    public init() {}

    public func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String? {
        if cancelled { throw CancellationError() }
        recorded.append(action)
        switch action {
        case let .click(_, _, at, _):
            if let at { cursor = at }
        case let .mouseMove(to):
            cursor = to
        case let .scroll(_, _, at, _):
            if let at { cursor = at }
        case let .drag(_, to, _):
            cursor = to
        case .cursorPosition:
            let p = cursor ?? PixelPoint(x: geometry.imageSize.width / 2, y: geometry.imageSize.height / 2)
            return "[\(p.x), \(p.y)]"
        default:
            break
        }
        return "OK"
    }

    public func cancelAll() async { cancelled = true }
    public func resetCancellation() async { cancelled = false }
}
