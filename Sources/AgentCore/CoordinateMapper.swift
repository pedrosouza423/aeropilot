import Foundation

public enum MappingError: Error, Equatable, Sendable {
    case outOfBounds(x: Int, y: Int, width: Int, height: Int)
    case invalidRegion(PixelRect, width: Int, height: Int)

    /// Texto em pt-BR para a UI e para o `tool_result` de erro.
    public var message: String {
        switch self {
        case let .outOfBounds(x, y, width, height):
            return "Coordenada (\(x), \(y)) fora da tela (largura \(width), altura \(height))."
        case let .invalidRegion(r, width, height):
            return "Região [\(r.x0), \(r.y0), \(r.x1), \(r.y1)] inválida para a tela (largura \(width), altura \(height))."
        }
    }
}

extension MappingError: LocalizedError {
    public var errorDescription: String? { message }
}

/// Converte entre pixels da imagem enviada ao modelo e pontos globais do macOS (spec 05).
public struct CoordinateMapper: Sendable {
    public let geometry: DisplayGeometry

    public init(geometry: DisplayGeometry) { self.geometry = geometry }

    /// Pixel da imagem → ponto global (mira o centro do pixel). Fora da imagem → erro; sem clamp.
    public func toScreen(_ p: PixelPoint) throws(MappingError) -> ScreenPoint {
        let w = geometry.imageSize.width
        let h = geometry.imageSize.height
        guard p.x >= 0, p.x < w, p.y >= 0, p.y < h else {
            throw .outOfBounds(x: p.x, y: p.y, width: w, height: h)
        }
        let sx = geometry.originPt.x + (Double(p.x) + 0.5) * geometry.sizePt.width / Double(w)
        let sy = geometry.originPt.y + (Double(p.y) + 0.5) * geometry.sizePt.height / Double(h)
        return ScreenPoint(x: sx, y: sy)
    }

    /// Ponto global → pixel da imagem, com clamp em `[0, tamanho-1]`.
    public func toPixel(_ s: ScreenPoint) -> PixelPoint {
        let w = geometry.imageSize.width
        let h = geometry.imageSize.height
        let px = (s.x - geometry.originPt.x) * Double(w) / geometry.sizePt.width
        let py = (s.y - geometry.originPt.y) * Double(h) / geometry.sizePt.height
        return PixelPoint(x: Self.clampedIndex(px, count: w), y: Self.clampedIndex(py, count: h))
    }

    /// Região em pixels → origem e tamanho em pontos. Exige `0 ≤ x0 < x1 ≤ w` e `0 ≤ y0 < y1 ≤ h`.
    public func toScreenRect(_ r: PixelRect) throws(MappingError) -> (origin: ScreenPoint, size: PointSize) {
        let w = geometry.imageSize.width
        let h = geometry.imageSize.height
        guard r.x0 >= 0, r.y0 >= 0, r.x1 > r.x0, r.y1 > r.y0, r.x1 <= w, r.y1 <= h else {
            throw .invalidRegion(r, width: w, height: h)
        }
        let scaleX = geometry.sizePt.width / Double(w)
        let scaleY = geometry.sizePt.height / Double(h)
        let origin = ScreenPoint(x: geometry.originPt.x + Double(r.x0) * scaleX,
                                 y: geometry.originPt.y + Double(r.y0) * scaleY)
        let size = PointSize(width: Double(r.x1 - r.x0) * scaleX, height: Double(r.y1 - r.y0) * scaleY)
        return (origin, size)
    }

    /// `floor` + clamp; valores não finitos (geometria degenerada) viram 0.
    private static func clampedIndex(_ value: Double, count: Int) -> Int {
        guard value.isFinite, count > 0 else { return 0 }
        let floored = value.rounded(.down)
        let upper = Double(count - 1)
        return Int(min(max(floored, 0), upper))
    }
}
