import Foundation

/// Reproduz o algoritmo de redimensionamento da API (spec 05, "ImageSizing"):
/// o maior tamanho com o mesmo aspecto tal que `ceil(w/28)*28 ≤ maxEdge`,
/// `ceil(h/28)*28 ≤ maxEdge` e `ceil(w/28)*ceil(h/28) ≤ maxTokens`.
public enum ImageSizing {
    public static let patch = 28

    public static func fit(_ size: PixelSize, maxEdge: Int, maxTokens: Int) -> PixelSize {
        let w = size.width
        let h = size.height
        // Tamanhos inválidos não têm o que redimensionar; devolve como veio.
        guard w > 0, h > 0 else { return size }
        if fits(w, h, maxEdge: maxEdge, maxTokens: maxTokens) { return size }
        if h > w {
            let swapped = fit(PixelSize(width: h, height: w), maxEdge: maxEdge, maxTokens: maxTokens)
            return PixelSize(width: swapped.height, height: swapped.width)
        }
        let aspect = Double(w) / Double(h)
        var lo = 1
        var hi = w
        while lo + 1 < hi {
            let mid = (lo + hi) / 2
            if fits(mid, scaledHeight(width: mid, aspect: aspect), maxEdge: maxEdge, maxTokens: maxTokens) {
                lo = mid
            } else {
                hi = mid
            }
        }
        return PixelSize(width: lo, height: scaledHeight(width: lo, aspect: aspect))
    }

    /// `true` quando a imagem cabe nos limites de borda e de tokens (blocos de 28 px).
    public static func fits(_ w: Int, _ h: Int, maxEdge: Int, maxTokens: Int) -> Bool {
        let cw = ceilDiv(w, patch)
        let ch = ceilDiv(h, patch)
        return cw * patch <= maxEdge && ch * patch <= maxEdge && cw * ch <= maxTokens
    }

    private static func ceilDiv(_ a: Int, _ b: Int) -> Int { (a + b - 1) / b }

    /// Arredondamento half-to-even (igual ao da API), com mínimo de 1.
    private static func scaledHeight(width: Int, aspect: Double) -> Int {
        max(Int((Double(width) / aspect).rounded(.toNearestOrEven)), 1)
    }
}
