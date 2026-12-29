import Foundation

/// Captura enviada ao modelo (spec 04): imagem codificada + geometria usada para mapear coordenadas.
public struct Screenshot: Sendable {
    public var data: Data
    /// "image/jpeg" ou "image/png".
    public var mediaType: String
    public var geometry: DisplayGeometry
    public init(data: Data, mediaType: String, geometry: DisplayGeometry) {
        self.data = data
        self.mediaType = mediaType
        self.geometry = geometry
    }
}

public enum PerceptionError: Error, Equatable, Sendable {
    case permissionDenied
    /// Tela bloqueada ou indisponível.
    case unavailable
    /// App bloqueado em primeiro plano: nada foi capturado.
    case blockedApp(name: String)
    /// Recurso previsto na spec mas fora desta etapa (ex.: `zoom`, T08).
    case unsupported(String)

    public var message: String {
        switch self {
        case .permissionDenied:
            return "Sem permissão de Gravação de Tela. Conceda-a nos Ajustes do Sistema e reinicie o AeroPilot."
        case .unavailable:
            return "Não foi possível capturar a tela (ela pode estar bloqueada ou indisponível)."
        case let .blockedApp(name):
            return "\(name) está na lista de apps bloqueados: a tela não foi capturada."
        case let .unsupported(what):
            return "\(what) não é suportado nesta versão."
        }
    }
}

extension PerceptionError: LocalizedError {
    public var errorDescription: String? { message }
}

public protocol ScreenPerceiving: Sendable {
    func capture() async throws -> Screenshot
    /// `region` em pixels da captura completa; as coordenadas seguintes continuam no espaço da captura completa.
    func zoom(region: PixelRect, in geometry: DisplayGeometry) async throws -> Screenshot
}
