# 05 — Percepção e atuação

## Captura de tela (ScreenCaptureKitCapturer)
- API: `SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)` → `SCDisplay` com `displayID == CGMainDisplayID()`.
- Filtro: `SCContentFilter(display:, excludingApplications: [app do AeroPilot], exceptingWindows: [])`, que exclui o painel, o overlay e os alertas do próprio app.
- Configuração: `SCStreamConfiguration` com `width`/`height` = tamanho **em pontos** do display (escala 1, não Retina), `showsCursor = true`, `capturesAudio = false`.
- Captura: `SCScreenshotManager.captureImage(contentFilter:configuration:)` → `CGImage`.
- Redimensionamento: calcular o tamanho-alvo com `ImageSizing.fit` (abaixo) e redesenhar em `CGContext` com interpolação alta. Codificar com `CGImageDestination` (JPEG q 0,8 padrão, ou PNG).
- Cache de `SCShareableContent`: renovar a cada captura é aceitável (~30 ms); otimizar só se o p95 > 250 ms.
- Erros: sem permissão → `PerceptionError.permissionDenied`; tela bloqueada ou indisponível → `PerceptionError.unavailable`. O dispatcher devolve: `"Error: Failed to capture screenshot. Display may be locked or unavailable."`.

### Zoom
*(F0.4: `zoom` lança `PerceptionError.unsupported` até o T08.)*
`zoom(region)` recebe a região em **pixels da imagem completa**. Converte para pontos com o `CoordinateMapper`, captura essa área com `SCStreamConfiguration.sourceRect` em **resolução nativa** (escala Retina, `width/height = rect × backingScaleFactor`) e redimensiona com `ImageSizing.fit`. As coordenadas que o modelo usar depois continuam no espaço da **captura completa**; a geometria da sessão não muda. Região inválida (x1 ≤ x0, fora da imagem) → `is_error`.

## Capturas locais para confirmação e revalidação
Usadas pelo `ContextProvider` para a miniatura do cartão e para os hashes de S0 e S1 ([07](07-safety-privacy.md#sequência-de-confirmação-e-revalidação)). **Nunca são enviadas à API** e são descartadas logo após o uso.
- **Mesmo filtro em S0 e S1:** `SCContentFilter` excluindo o app AeroPilot, de modo que painel, cartão e overlay nunca aparecem, e `showsCursor = false`.
- **Tela inteira para hash:** captura do display em escala 1; remove a faixa da barra de menus (altura de `NSStatusBar.system.thickness` + 2 pt, porque o relógio muda); converte para cinza; redimensiona para 33×20 com interpolação de área; **dHash** = bit 1 quando o pixel é mais claro que o vizinho da direita (32×20 = 640 bits).
- **Região do alvo:** recorte de 96×96 pt centrado no ponto-alvo (limitado às bordas da tela), em cinza, redimensionado para 17×16, com dHash 16×16 (256 bits; a distância máxima padrão de 10 bits se refere a esses 256).
- **Ações de teclado:** a região é o frame do elemento focado do app alvo (se disponível); senão, só o hash da tela inteira.
- **Miniatura:** recorte de 240×160 pt ao redor do alvo, em escala nativa, com marcador em cruz desenhado localmente; PNG em memória.
- Distância de Hamming via `popcount` em `UInt64`. Implementação pura em `AgentCore` (`PerceptualHash.dHash(grayscale:width:height:)` e `hamming`), testável com matrizes sintéticas.
- Latência-alvo de S1 (captura + hashes + AX): p95 < 150 ms.

## ImageSizing
Reproduz o algoritmo de redimensionamento da API: maior tamanho com o mesmo aspecto tal que
`ceil(w/28)*28 ≤ maxEdge`, `ceil(h/28)*28 ≤ maxEdge` e `ceil(w/28)*ceil(h/28) ≤ maxTokens`.
```swift
public enum ImageSizing {
  public static func fit(_ size: PixelSize, maxEdge: Int, maxTokens: Int) -> PixelSize
}
```
Algoritmo (busca binária na largura; se a altura for maior, troca os eixos, resolve e destroca; arredondamento banker's, `round half to even`, igual ao da API):
```
fits(w,h) = ceil(w/28)*28 <= maxEdge && ceil(h/28)*28 <= maxEdge && ceil(w/28)*ceil(h/28) <= maxTokens
if fits(W,H): return (W,H)
if H > W: return swap(fit(H,W))
aspect = W/H; lo = 1; hi = W
while lo+1 < hi: mid=(lo+hi)/2; if fits(mid, max(roundHalfEven(mid/aspect),1)) lo=mid else hi=mid
return (lo, max(roundHalfEven(lo/aspect),1))
```
Casos de teste obrigatórios (padrão `maxEdge = 1568`, `maxTokens = 1568`):

| Entrada | Saída esperada |
|---|---|
| 1920×1080 | 1456×819 |
| 1075×1520 | 924×1307 |
| 1024×768 | 1024×768 (já cabe) |
| 1536×960 (Mac de referência, em pontos) | 1389×868 |
| 1512×982 | 1372×891 |

Tier de alta resolução (`maxEdge = 2576`, `maxTokens = 4784`): 3072×1920 → 2420×1512.
Além dos valores, os testes validam as 3 inequações e a maximalidade (largura + 1 não cabe). Largura ou altura ≤ 0 devolvem a entrada sem alteração (F0.2).

## CoordinateMapper
```swift
public struct CoordinateMapper: Sendable {
  public init(geometry: DisplayGeometry)
  public func toScreen(_ p: PixelPoint) throws(MappingError) -> ScreenPoint     // erro se fora de [0,w)×[0,h)
  public func toPixel(_ s: ScreenPoint) -> PixelPoint                           // clamp na imagem
  public func toScreenRect(_ r: PixelRect) throws(MappingError) -> (origin: ScreenPoint, size: PointSize)
}
```
Fórmulas: `sx = originPt.x + (Double(p.x) + 0.5) * sizePt.width / Double(imageSize.width)` (idem y; `+0.5` mira o centro do pixel). Inversa: `px = Int(floor((sx - originPt.x) * imageW / sizePt.width))`, com clamp em `[0, imageW-1]`.
Coordenadas do modelo fora da imagem → `MappingError.outOfBounds`, devolvido como `is_error` "Coordenada (x, y) fora da tela (largura W, altura H)." (não fazer clamp silencioso em ações; clamp só em `cursor_position`).
`toScreenRect` exige `0 ≤ x0 < x1 ≤ w` e `0 ≤ y0 < y1 ≤ h` (`PixelRect`: `x0,y0` inclusivos; `x1,y1` exclusivos) e não soma o `+0.5` do pixel: origem = `originPt + (x0, y0) × escala`, tamanho = `(x1−x0, y1−y0) × escala`. Região inválida → `MappingError.invalidRegion` (mensagem pt-BR; `is_error`). `toPixel` com geometria degenerada (tamanho 0) devolve `(0, 0)` em vez de falhar. *(F0.2: `invalidRegion` é novo; a spec só previa `outOfBounds`.)*
Testes: ida e volta (erro ≤ 1 px), cantos, fora dos limites, `originPt` diferente de zero, escalas 1389/1536 e 1024/1024.

## Atuação (CGEventActuator)
### Princípios
- Fonte: `CGEventSource(stateID: .privateState)`; todo evento recebe `event.setIntegerValueField(.eventSourceUserData, value: 0xAE60)`. O `TakeoverMonitor` ignora eventos com essa marca.
- Postagem: `event.post(tap: .cghidEventTap)`.
- **Antes de cada `post`**, checar `isCancelled`; se `true`, lançar `CancellationError` (sem postar).
- Rastrear o estado pressionado (modificadores e botão esquerdo) e soltar tudo em `cancelAll()` e em qualquer erro.
- Requer Acessibilidade (`AXIsProcessTrusted()`); sem ela → `ActuationError.permissionDenied`.
- *(F0.4)* `drag`, `left_mouse_down/up` e `hold_key` lançam `ActuationError.unsupported` até o T09. Eventos de tecla de modificador chegam ao sistema como `flagsChanged` (conversão do próprio CGEvent).

### Mouse
| Ação | Implementação |
|---|---|
| mover | `CGEvent(mouseEventSource:, mouseType: .mouseMoved, mouseCursorPosition:, mouseButton: .left)` |
| clique (count n) | Para i em 1…n: down e up com `.mouseEventClickState = i`, 30 ms entre pares; mover antes se houver coordenada |
| right / middle | `.rightMouseDown/Up`, `.otherMouseDown/Up` (button `.center`) |
| sem coordenada | usar a posição atual (`CGEvent(source: nil)?.location`) |
| modificadores | `event.flags = flags` em down/up |
| drag | mover para `from`; `leftMouseDown`; 10 eventos `.leftMouseDragged` interpolados (16 ms entre eles); `leftMouseUp` em `to` |
| down / up | `leftMouseDown`/`leftMouseUp` na posição atual (marca o estado pressionado) |
| scroll | mover para `coordinate` se houver; `CGEvent(scrollWheelEvent2Source:, units: .line, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0)` com `dy = ±amount` (up = +), `dx = ±amount` (left = +); 1 evento por unidade com 10 ms entre eles, para apps que ignoram deltas grandes |
| cursor_position | retornar `"[x, y]"` em pixels da imagem via `toPixel` |

### Teclado
- `type(text)`: dividir em blocos de até 20 unidades UTF-16 (sem partir pares substitutos); para cada bloco, keyDown com `keyboardSetUnicodeString` e keyUp; 8 ms entre blocos. `\n` → evento `Return`; `\t` → `Tab`. Independe do layout de teclado.
- `key(chord, repeat)`: modificadores down (em ordem), tecla down/up, modificadores up (em ordem inversa); 15 ms entre repetições.
- `hold_key(chord, duration)`: down; espera cancelável em fatias de 50 ms; up.
- `wait(duration)`: `clock.sleep` cancelável.

### DryRunActuator
Implementa `InputActuating` sem postar nada: registra a ação (para a UI e o log) e retorna `"OK"` (ou `"[x, y]"` de um cursor virtual mantido por ele). Usado em testes, no onboarding e no modo de teste.

## Tabela KeySpec
Parser `KeySpec.parse(_ s: String) throws -> KeyChord`, com `KeyChord { key: KeyCode?; modifiers: Set<Modifier> }`. Regras:
- Separador `+`; case-insensitive; espaços ignorados nas bordas. Ex.: `"ctrl+s"`, `"super+shift+T"`, `"Return"`, `"cmd+option+esc"`.
- Um acorde só de modificadores (ex.: `"shift"`) é válido para `hold_key`.
- Tokens desconhecidos → `KeySpecError.unknownKey(token)`. Também: `KeySpecError.empty` (texto vazio) e `KeySpecError.multipleKeys(a, b)` (mais de uma tecla não modificadora, ex.: `"a+b"`). Também `KeySpecError.notAModifier(token)`, de `KeySpec.parseModifiers(_:)` (usado no `text` de cliques e scroll: só modificadores; vazio = nenhum). Cada erro tem `message` em pt-BR. *(F0.2: os dois últimos são novos; a spec só previa `unknownKey`.)*
- Normalização para comparação na política (`KeySpec.normalize(_:)`): modificadores em ordem fixa `ctrl+alt+shift+super+fn`, depois o **nome canônico** da tecla em minúsculas, que é o **primeiro token** de cada linha das tabelas abaixo (ex.: `"super+q"`; `Enter`→`return`; `Delete`/`BackSpace`→`backspace`; `Esc`→`escape`). Sinônimos com o mesmo keycode normalizam igual. *(F0.2: define o que "tecla em minúsculas" significa para sinônimos.)*
- `Modifier.keyCode` (coluna "Keycode" da tabela de modificadores) vive no `AgentCore`; as flags (`.maskCommand` etc.) ficam no `MacPlatform`, porque o `AgentCore` não importa CoreGraphics.

**Modificadores**
| Tokens aceitos | Modifier | Flag | Keycode (para down/up) |
|---|---|---|---|
| `super`, `cmd`, `command`, `meta`, `win` | command | `.maskCommand` | 0x37 |
| `ctrl`, `control` | control | `.maskControl` | 0x3B |
| `alt`, `option`, `opt` | option | `.maskAlternate` | 0x3A |
| `shift` | shift | `.maskShift` | 0x38 |
| `fn` | function | `.maskSecondaryFn` | 0x3F |

**Teclas especiais**
| Tokens aceitos | Keycode |
|---|---|
| `Return`, `Enter`, `KP_Enter` | 0x24 (KP_Enter = 0x4C) |
| `Tab` | 0x30 |
| `space` | 0x31 |
| `BackSpace`, `Backspace`, `Delete` (o macOS chama de Delete) | 0x33 |
| `Delete_Forward`, `KP_Delete`, `ForwardDelete` | 0x75 |
| `Escape`, `Esc` | 0x35 |
| `Left`, `Right`, `Down`, `Up` | 0x7B, 0x7C, 0x7D, 0x7E |
| `Home`, `End` | 0x73, 0x77 |
| `Page_Up`, `Prior`, `PageUp` | 0x74 |
| `Page_Down`, `Next`, `PageDown` | 0x79 |
| `Help`, `Insert` | 0x72 |
| `Caps_Lock` | 0x39 |
| `F1`…`F12` | 0x7A, 0x78, 0x63, 0x76, 0x60, 0x61, 0x62, 0x64, 0x65, 0x6D, 0x67, 0x6F |
| `F13`…`F16` | 0x69, 0x6B, 0x71, 0x6A |

> Atenção: no estilo xdotool, `Delete` significa Delete-forward. No macOS o usuário chama de Delete a tecla de apagar para trás. **Decisão:** `Delete` → 0x33 (para trás), porque o modelo tende a usar os nomes do macOS no contexto do Mac; `Delete_Forward`/`KP_Delete` → 0x75. Registrado aqui; revisar com dados do E2E.

**Letras, dígitos e pontuação (posições ANSI)**
| Token | Keycode | Token | Keycode | Token | Keycode |
|---|---|---|---|---|---|
| a | 0x00 | b | 0x0B | c | 0x08 |
| d | 0x02 | e | 0x0E | f | 0x03 |
| g | 0x05 | h | 0x04 | i | 0x22 |
| j | 0x26 | k | 0x28 | l | 0x25 |
| m | 0x2E | n | 0x2D | o | 0x1F |
| p | 0x23 | q | 0x0C | r | 0x0F |
| s | 0x01 | t | 0x11 | u | 0x20 |
| v | 0x09 | w | 0x0D | x | 0x07 |
| y | 0x10 | z | 0x06 | 0 | 0x1D |
| 1 | 0x12 | 2 | 0x13 | 3 | 0x14 |
| 4 | 0x15 | 5 | 0x17 | 6 | 0x16 |
| 7 | 0x1A | 8 | 0x1C | 9 | 0x19 |
| `minus`, `-` | 0x1B | `equal`, `=` | 0x18 | `bracketleft`, `[` | 0x21 |
| `bracketright`, `]` | 0x1E | `backslash`, `\` | 0x2A | `semicolon`, `;` | 0x29 |
| `apostrophe`, `'` | 0x27 | `grave`, `` ` `` | 0x32 | `comma`, `,` | 0x2B |
| `period`, `.` | 0x2F | `slash`, `/` | 0x2C | | |

Letras maiúsculas em acordes (`super+shift+T`) mapeiam para a mesma tecla; o `shift` precisa vir explícito (`"T"` sozinho não adiciona shift).

**Limitação conhecida (MVP):** os keycodes são posicionais ANSI. Em layouts como ABNT2, as letras coincidem, mas parte da pontuação não. Para texto use sempre `type` (Unicode, independe do layout). Fase 2: resolver pela tabela do layout ativo com `UCKeyTranslate`.

## ContextProvider
- `frontmostApp`: `NSWorkspace.shared.frontmostApplication` → `bundleIdentifier` + `localizedName`.
- `appUnderTarget`: `CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)`; primeira janela (ordem z) cujo `kCGWindowBounds` contém o ponto e cujo `kCGWindowLayer == 0`; usar `kCGWindowOwnerPID` → `NSRunningApplication` para o bundle ID. Ignorar janelas do próprio AeroPilot.
- `focusedElementIsSecure`: `AXUIElementCreateSystemWide()` → `kAXFocusedUIElementAttribute` → `kAXSubroleAttribute == kAXSecureTextFieldSubrole`, com timeout AX de 0,25 s (`AXUIElementSetMessagingTimeout`). Em erro, assume `false` e loga.
