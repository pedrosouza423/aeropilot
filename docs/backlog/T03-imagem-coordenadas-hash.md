# T03 — ImageSizing, CoordinateMapper e PerceptualHash

**Depende de:** T01 · **RFs:** RF03, RF07 · **Specs:** [05-perception-actuation.md](../specs/05-perception-actuation.md) (ImageSizing, CoordinateMapper, Capturas locais para confirmação e revalidação)

## Objetivo
Implementar a matemática pura de redimensionamento, mapeamento de coordenadas e hash perceptual, todos no `AgentCore` e sem dependência de AppKit ou CoreGraphics.

## Arquivos
- `Sources/AgentCore/ImageSizing.swift`: `ImageSizing.fit(_:maxEdge:maxTokens:)`, com arredondamento half-to-even.
- `Sources/AgentCore/CoordinateMapper.swift`: `toScreen`, `toPixel`, `toScreenRect`, `MappingError`.
- `Sources/AgentCore/PerceptualHash.swift`: `dHash(grayscale: [UInt8], width:, height:) -> [UInt8]` (a entrada já vem redimensionada para (w+1)×h; saída em bits empacotados), `hamming(_:_:) -> Int`, `regionRect(around:screenSize:sizePt:) -> ScreenRect` (96×96 pt limitado às bordas).

## Critérios de aceite
- [ ] Casos da tabela da spec 05: 1920×1080 → 1456×819; 1075×1520 → 924×1307; 1024×768 inalterado; 1536×960 → 1389×868; 1512×982 → 1372×891; alta resolução 3072×1920 → 2420×1512.
- [ ] Mapeamento com erro de ida e volta ≤ 1 px; fora da imagem → erro (sem clamp silencioso em ações).
- [ ] dHash determinístico; `hamming` correto.

## Testes
- `ImageSizingTests`: casos fixos + propriedade (cabe e é maximal) em 200 tamanhos aleatórios com seed fixa.
- `CoordinateMapperTests`: ida e volta, cantos, fora dos limites, origem ≠ 0, escalas não inteiras.
- `PerceptualHashTests`: matrizes sintéticas (gradiente → bits esperados), imagem idêntica → 0, uma coluna alterada → distância > 0, `regionRect` nas bordas.

## Fora do escopo
Captura e conversão de `CGImage` para cinza (T08/T14).
