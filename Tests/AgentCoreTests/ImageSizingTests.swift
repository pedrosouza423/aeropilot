import Testing
@testable import AgentCore

struct ImageSizingTests {
    static let cases: [(PixelSize, PixelSize)] = [
        (PixelSize(width: 1920, height: 1080), PixelSize(width: 1456, height: 819)),
        (PixelSize(width: 1075, height: 1520), PixelSize(width: 924, height: 1307)),
        (PixelSize(width: 1024, height: 768), PixelSize(width: 1024, height: 768)),
        (PixelSize(width: 1536, height: 960), PixelSize(width: 1389, height: 868)),
        (PixelSize(width: 1512, height: 982), PixelSize(width: 1372, height: 891)),
    ]

    @Test(arguments: cases)
    func tabelaDaSpec(input: PixelSize, expected: PixelSize) {
        #expect(ImageSizing.fit(input, maxEdge: 1568, maxTokens: 1568) == expected)
    }

    @Test func altaResolucao() {
        let r = ImageSizing.fit(PixelSize(width: 3072, height: 1920), maxEdge: 2576, maxTokens: 4784)
        #expect(r == PixelSize(width: 2420, height: 1512))
    }

    @Test func tamanhoInvalidoVoltaIgual() {
        #expect(ImageSizing.fit(PixelSize(width: 0, height: 500), maxEdge: 1568, maxTokens: 1568) == PixelSize(width: 0, height: 500))
    }

    /// Cabe nas 3 inequações e é maximal (largura + 1 não cabe), em 300 tamanhos pseudoaleatórios (seed fixa).
    @Test func cabeEEMaximal() {
        var rng = SplitMix64(seed: 0xAE60)
        for _ in 0..<300 {
            let size = PixelSize(width: Int(rng.next() % 5000) + 1, height: Int(rng.next() % 5000) + 1)
            let out = ImageSizing.fit(size, maxEdge: 1568, maxTokens: 1568)
            #expect(ImageSizing.fits(out.width, out.height, maxEdge: 1568, maxTokens: 1568), "\(size) → \(out)")
            if out != size {
                // Maximal no eixo largo: aumentar 1 px na largura (com a altura proporcional) não cabe.
                let landscape = size.width >= size.height
                let big = landscape ? out.width : out.height
                let aspect = landscape ? Double(size.width) / Double(size.height) : Double(size.height) / Double(size.width)
                let nextOther = max(Int((Double(big + 1) / aspect).rounded(.toNearestOrEven)), 1)
                let fitsNext = landscape
                    ? ImageSizing.fits(big + 1, nextOther, maxEdge: 1568, maxTokens: 1568)
                    : ImageSizing.fits(nextOther, big + 1, maxEdge: 1568, maxTokens: 1568)
                #expect(!fitsNext, "\(size) → \(out) não é maximal")
            }
        }
    }
}

struct SplitMix64 {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
