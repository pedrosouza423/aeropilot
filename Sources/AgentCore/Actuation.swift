import Foundation

public enum ActuationError: Error, Equatable, Sendable {
    /// Sem permissão de Acessibilidade.
    case permissionDenied
    /// App bloqueado em primeiro plano: nenhuma ação foi executada.
    case blockedApp(name: String)
    /// Ação conhecida, mas fora do que esta versão executa.
    case unsupported(String)
    case invalidCoordinate(MappingError)
    /// O sistema não criou o evento (CGEvent devolveu nil).
    case eventCreationFailed

    public var message: String {
        switch self {
        case .permissionDenied:
            return "Sem permissão de Acessibilidade. Conceda-a nos Ajustes do Sistema."
        case let .blockedApp(name):
            return "\(name) está na lista de apps bloqueados: nenhuma ação foi executada."
        case .unsupported:
            return "Ação não suportada nesta versão."
        case let .invalidCoordinate(e):
            return e.message
        case .eventCreationFailed:
            return "O sistema não conseguiu criar o evento de entrada."
        }
    }
}

extension ActuationError: LocalizedError {
    public var errorDescription: String? { message }
}

public protocol InputActuating: Sendable {
    /// Texto opcional para o `tool_result` (ex.: "[x, y]"); lança em falha. Cancelado → `CancellationError`.
    func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String?
    /// Marca o cancelamento (imediato) e solta teclas e botões presos.
    func cancelAll() async
    func resetCancellation() async
}
