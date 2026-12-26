import Foundation

public struct PixelPoint: Equatable, Sendable, Codable {
    public var x: Int
    public var y: Int
    public init(x: Int, y: Int) { self.x = x; self.y = y }
}

public struct PixelSize: Equatable, Sendable, Codable {
    public var width: Int
    public var height: Int
    public init(width: Int, height: Int) { self.width = width; self.height = height }
}

/// Retângulo em pixels da imagem: `x0,y0` inclusivo; `x1,y1` exclusivo.
public struct PixelRect: Equatable, Sendable, Codable {
    public var x0: Int
    public var y0: Int
    public var x1: Int
    public var y1: Int
    public init(x0: Int, y0: Int, x1: Int, y1: Int) {
        self.x0 = x0; self.y0 = y0; self.x1 = x1; self.y1 = y1
    }
}

/// Pontos globais do macOS (origem no topo-esquerdo do display principal).
public struct ScreenPoint: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

public struct PointSize: Equatable, Sendable {
    public var width: Double
    public var height: Double
    public init(width: Double, height: Double) { self.width = width; self.height = height }
}

public struct DisplayGeometry: Equatable, Sendable {
    public var displayID: UInt32
    /// Origem do display em coordenadas globais.
    public var originPt: ScreenPoint
    public var sizePt: PointSize
    /// Tamanho da imagem enviada ao modelo.
    public var imageSize: PixelSize

    public init(displayID: UInt32, originPt: ScreenPoint, sizePt: PointSize, imageSize: PixelSize) {
        self.displayID = displayID
        self.originPt = originPt
        self.sizePt = sizePt
        self.imageSize = imageSize
    }
}
