import AgentCore
import CoreGraphics
import Foundation
import ImageIO

public enum ImageEncodingError: Error, Equatable, Sendable {
    case contextCreationFailed
    case encodingFailed
}

/// Redimensionamento e codificação de capturas (spec 05). Puro: opera sobre `CGImage` já criado.
public enum ImageEncoding {
    /// Limites do tier padrão da API (spec 05, ImageSizing).
    public static let maxEdge = 1568
    public static let maxTokens = 1568

    /// Redesenha `image` em `size` com interpolação alta.
    public static func resize(_ image: CGImage, to size: PixelSize) throws -> CGImage {
        if image.width == size.width && image.height == size.height { return image }
        guard let ctx = CGContext(
            data: nil, width: size.width, height: size.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { throw ImageEncodingError.contextCreationFailed }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        guard let out = ctx.makeImage() else { throw ImageEncodingError.contextCreationFailed }
        return out
    }

    /// JPEG (qualidade 0,8 por padrão) em memória.
    public static func jpeg(_ image: CGImage, quality: Double = 0.8) throws -> Data {
        try encode(image, type: "public.jpeg", quality: quality)
    }

    public static func png(_ image: CGImage) throws -> Data {
        try encode(image, type: "public.png", quality: nil)
    }

    private static func encode(_ image: CGImage, type: String, quality: Double?) throws -> Data {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, type as CFString, 1, nil) else {
            throw ImageEncodingError.encodingFailed
        }
        var props: [CFString: Any] = [:]
        if let quality { props[kCGImageDestinationLossyCompressionQuality] = quality }
        CGImageDestinationAddImage(dest, image, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { throw ImageEncodingError.encodingFailed }
        return data as Data
    }

    /// Imagem bruta (resolução do display em pontos) → `Screenshot` já no tamanho do modelo.
    public static func screenshot(from image: CGImage, displayID: UInt32, originPt: ScreenPoint,
                                  sizePt: PointSize) throws -> Screenshot {
        let target = ImageSizing.fit(PixelSize(width: image.width, height: image.height),
                                     maxEdge: maxEdge, maxTokens: maxTokens)
        let resized = try resize(image, to: target)
        let data = try jpeg(resized)
        return Screenshot(
            data: data, mediaType: "image/jpeg",
            geometry: DisplayGeometry(displayID: displayID, originPt: originPt, sizePt: sizePt, imageSize: target))
    }
}
