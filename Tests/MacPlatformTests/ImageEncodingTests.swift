import AgentCore
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import MacPlatform

/// Imagem sintética em memória: nenhuma captura de tela.
func syntheticImage(width: Int, height: Int) throws -> CGImage {
    let ctx = try #require(CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    ctx.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.9, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return try #require(ctx.makeImage())
}

func decodedSize(_ data: Data) throws -> (Int, Int) {
    let src = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let img = try #require(CGImageSourceCreateImageAtIndex(src, 0, nil))
    return (img.width, img.height)
}

struct ImageEncodingTests {
    @Test func redimensionaParaOTamanhoPedido() throws {
        let out = try ImageEncoding.resize(try syntheticImage(width: 1536, height: 960), to: PixelSize(width: 1389, height: 868))
        #expect(out.width == 1389 && out.height == 868)
    }

    @Test func screenshotDoMacDeReferenciaTem1389x868() throws {
        let shot = try ImageEncoding.screenshot(
            from: try syntheticImage(width: 1536, height: 960), displayID: 7,
            originPt: ScreenPoint(x: 0, y: 0), sizePt: PointSize(width: 1536, height: 960))
        #expect(shot.geometry.imageSize == PixelSize(width: 1389, height: 868))
        #expect(shot.geometry.sizePt == PointSize(width: 1536, height: 960))
        #expect(shot.geometry.displayID == 7)
        #expect(shot.mediaType == "image/jpeg")
        let (w, h) = try decodedSize(shot.data)
        #expect(w == 1389 && h == 868)
        // cabe nos limites da API
        #expect((w + 27) / 28 * 28 <= 1568 && (h + 27) / 28 * 28 <= 1568)
        #expect((w + 27) / 28 * ((h + 27) / 28) <= 1568)
    }

    @Test func imagemQueJaCabeNaoEReamostrada() throws {
        let shot = try ImageEncoding.screenshot(
            from: try syntheticImage(width: 1024, height: 768), displayID: 1,
            originPt: ScreenPoint(x: 0, y: 0), sizePt: PointSize(width: 1024, height: 768))
        #expect(shot.geometry.imageSize == PixelSize(width: 1024, height: 768))
    }

    @Test func jpegEPngSaoDecodificaveis() throws {
        let img = try syntheticImage(width: 40, height: 30)
        let jpg = try ImageEncoding.jpeg(img)
        let png = try ImageEncoding.png(img)
        #expect(jpg.starts(with: [0xFF, 0xD8]))
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
        #expect(try decodedSize(jpg) == (40, 30))
        #expect(try decodedSize(png) == (40, 30))
    }
}
