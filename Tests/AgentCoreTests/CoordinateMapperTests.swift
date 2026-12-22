import Testing
@testable import AgentCore

struct CoordinateMapperTests {
    static func geometry(origin: ScreenPoint = ScreenPoint(x: 0, y: 0),
                         pt: PointSize = PointSize(width: 1536, height: 960),
                         image: PixelSize = PixelSize(width: 1389, height: 868)) -> DisplayGeometry {
        DisplayGeometry(displayID: 1, originPt: origin, sizePt: pt, imageSize: image)
    }

    @Test func centroDoPixelNoMacDeReferencia() throws {
        let m = CoordinateMapper(geometry: Self.geometry())
        let s = try m.toScreen(PixelPoint(x: 0, y: 0))
        #expect(abs(s.x - 0.5 * 1536 / 1389) < 1e-9)
        #expect(abs(s.y - 0.5 * 960 / 868) < 1e-9)
    }

    @Test(arguments: [
        Self.geometry(),
        Self.geometry(pt: PointSize(width: 1024, height: 1024), image: PixelSize(width: 1024, height: 1024)),
        Self.geometry(origin: ScreenPoint(x: -1920, y: 120), pt: PointSize(width: 1920, height: 1080), image: PixelSize(width: 1456, height: 819)),
    ])
    func idaEVoltaComErroDeNoMaximo1Pixel(g: DisplayGeometry) throws {
        let m = CoordinateMapper(geometry: g)
        let w = g.imageSize.width, h = g.imageSize.height
        for (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w / 2, h / 2), (17, 301)] {
            let back = m.toPixel(try m.toScreen(PixelPoint(x: x, y: y)))
            #expect(abs(back.x - x) <= 1 && abs(back.y - y) <= 1, "(\(x), \(y)) → \(back)")
        }
    }

    @Test func origemDiferenteDeZero() throws {
        let g = Self.geometry(origin: ScreenPoint(x: 100, y: -50), pt: PointSize(width: 200, height: 100), image: PixelSize(width: 200, height: 100))
        let m = CoordinateMapper(geometry: g)
        let s = try m.toScreen(PixelPoint(x: 10, y: 20))
        #expect(s == ScreenPoint(x: 110.5, y: -29.5))
    }

    @Test(arguments: [(-1, 0), (0, -1), (1389, 0), (0, 868), (5000, 5000)])
    func foraDosLimitesLancaErro(x: Int, y: Int) {
        let m = CoordinateMapper(geometry: Self.geometry())
        #expect(throws: MappingError.outOfBounds(x: x, y: y, width: 1389, height: 868)) {
            try m.toScreen(PixelPoint(x: x, y: y))
        }
    }

    @Test func mensagemEmPtBR() {
        let e = MappingError.outOfBounds(x: 1500, y: 10, width: 1389, height: 868)
        #expect(e.message == "Coordenada (1500, 10) fora da tela (largura 1389, altura 868).")
    }

    @Test func toPixelFazClampNasBordas() {
        let m = CoordinateMapper(geometry: Self.geometry())
        #expect(m.toPixel(ScreenPoint(x: -50, y: -50)) == PixelPoint(x: 0, y: 0))
        #expect(m.toPixel(ScreenPoint(x: 9999, y: 9999)) == PixelPoint(x: 1388, y: 867))
    }

    @Test func geometriaDegeneradaNaoCrasha() {
        let g = Self.geometry(pt: PointSize(width: 0, height: 0), image: PixelSize(width: 0, height: 0))
        #expect(CoordinateMapper(geometry: g).toPixel(ScreenPoint(x: 5, y: 5)) == PixelPoint(x: 0, y: 0))
    }

    @Test func retangulo() throws {
        let g = Self.geometry(origin: ScreenPoint(x: 10, y: 20), pt: PointSize(width: 200, height: 100), image: PixelSize(width: 100, height: 50))
        let m = CoordinateMapper(geometry: g)
        let r = try m.toScreenRect(PixelRect(x0: 10, y0: 5, x1: 60, y1: 25))
        #expect(r.origin == ScreenPoint(x: 30, y: 30))
        #expect(r.size == PointSize(width: 100, height: 40))
        // Imagem inteira.
        let all = try m.toScreenRect(PixelRect(x0: 0, y0: 0, x1: 100, y1: 50))
        #expect(all.size == PointSize(width: 200, height: 100))
    }

    @Test(arguments: [
        PixelRect(x0: 10, y0: 0, x1: 10, y1: 5), PixelRect(x0: 20, y0: 0, x1: 10, y1: 5),
        PixelRect(x0: -1, y0: 0, x1: 10, y1: 5), PixelRect(x0: 0, y0: 0, x1: 101, y1: 5),
        PixelRect(x0: 0, y0: 0, x1: 10, y1: 51),
    ])
    func retanguloInvalido(r: PixelRect) {
        let m = CoordinateMapper(geometry: Self.geometry(pt: PointSize(width: 200, height: 100), image: PixelSize(width: 100, height: 50)))
        #expect(throws: MappingError.invalidRegion(r, width: 100, height: 50)) { try m.toScreenRect(r) }
    }
}
