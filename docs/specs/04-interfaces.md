# 04 — Interfaces, tipos e formatos

As assinaturas abaixo são o **contrato**. Nomes de propriedades privadas e detalhes internos ficam livres; mudanças no contrato exigem atualizar esta spec.

## Tipos de domínio (AgentCore)
```swift
public struct PixelPoint: Equatable, Sendable, Codable { public var x: Int; public var y: Int }
public struct PixelSize:  Equatable, Sendable, Codable { public var width: Int; public var height: Int }
public struct PixelRect:  Equatable, Sendable, Codable { public var x0, y0, x1, y1: Int }
public struct ScreenPoint: Equatable, Sendable { public var x: Double; public var y: Double } // pontos globais do macOS (origem topo-esquerda do display principal)

public struct DisplayGeometry: Equatable, Sendable {
  public var displayID: UInt32
  public var originPt: ScreenPoint      // origem do display em coordenadas globais
  public var sizePt: PointSize          // struct PointSize { width: Double; height: Double }, Equatable/Sendable
  public var imageSize: PixelSize       // tamanho da imagem enviada ao modelo
}

public struct Screenshot: Sendable {
  public var data: Data                 // JPEG ou PNG codificado
  public var mediaType: String          // "image/jpeg" | "image/png"
  public var geometry: DisplayGeometry
}

public enum Modifier: String, Sendable, CaseIterable { case shift, control, option, command, function }

public enum ScrollDirection: String, Sendable, Codable { case up, down, left, right }

public enum InputAction: Equatable, Sendable {
  case screenshot
  case zoom(region: PixelRect)
  case click(button: MouseButton, count: Int, at: PixelPoint?, modifiers: Set<Modifier>) // left/right/middle; count 1|2|3
  case drag(from: PixelPoint, to: PixelPoint, modifiers: Set<Modifier>)
  case mouseMove(to: PixelPoint)
  case leftMouseDown
  case leftMouseUp
  case cursorPosition
  case scroll(direction: ScrollDirection, amount: Int, at: PixelPoint?, modifiers: Set<Modifier>)
  case type(text: String)
  case key(KeyChord, repeat: Int)       // repeat 1…100
  case holdKey(KeyChord, duration: Double) // ≤ 300 s
  case wait(duration: Double)           // ≤ 300 s
}
public enum MouseButton: Sendable { case left, right, middle }   // Equatable sintetizado (F0.2)
// KeyChord { key: KeyCode?; modifiers } e KeyCode { code: UInt16; name: String (canônico) } vivem em Input.swift (F0.2).

/// Converte um tool_use do toolset para InputAction. Falhas viram tool_result de erro.
public enum ToolsetDecoder {
  public static func decode(name: String, input: JSONValue) throws(ToolInputError) -> InputAction
}
```
Mapeamento de membros → `InputAction`:

| Membro | Input (API) | InputAction |
|---|---|---|
| `screenshot` | `{}` | `.screenshot` |
| `zoom` | `region: [x0,y0,x1,y1]` | `.zoom` |
| `left_click` / `right_click` / `middle_click` | `coordinate?`, `text?` (modificadores) | `.click(button, 1, …)` |
| `double_click` / `triple_click` | idem | `.click(.left, 2 / 3, …)` |
| `left_click_drag` | `start_coordinate`, `coordinate`, `text?` | `.drag` |
| `mouse_move` | `coordinate` | `.mouseMove` |
| `left_mouse_down` / `left_mouse_up` | `{}` | `.leftMouseDown` / `.leftMouseUp` |
| `cursor_position` | `{}` | `.cursorPosition` |
| `scroll` | `scroll_direction`, `scroll_amount`, `coordinate?`, `text?` | `.scroll` |
| `type` | `text` | `.type` |
| `key` | `text`, `repeat?` (1–100, padrão 1) | `.key` |
| `hold_key` | `text`, `duration` | `.holdKey` |
| `wait` | `duration` | `.wait` |

Modificadores em `text` de clique/scroll: `shift`, `ctrl`, `alt`, `super` (e sinônimos de [05](05-perception-actuation.md#tabela-keyspec)), unidos por `+`. Entradas inválidas ou fora dos limites → `ToolInputError` com mensagem legível, devolvida como `is_error`.

**F0.3:** `ToolsetDecoder` decodifica só os 10 membros suportados na F0 (`screenshot`, `left_click`, `right_click`, `double_click`, `mouse_move`, `type`, `key`, `scroll`, `wait`, `cursor_position`); os demais 7 e nomes desconhecidos lançam `ToolInputError.unsupportedMember` (o adaptador os devolve como `TurnItem.unsupported`, e o loop responde `is_error` "Ação não suportada nesta versão."). Limites decididos: `scroll_amount` 1…100; `key` exige uma tecla (só modificadores é inválido; vale só para `hold_key`); coordenadas só com inteiros. `APIKeyProviding { func apiKey() throws -> String? }` vive no `AgentCore` e é implementado pelo `KeychainStore` (MacPlatform).

`JSONValue`: enum Codable genérico (`null/bool/number/string/array/object`) para inputs e blocos desconhecidos.

## Política
```swift
public enum RiskLevel: String, Sendable { case low, medium, high }
public enum PolicyDecision: Equatable, Sendable {
  case allow
  case confirm(reason: String, risk: RiskLevel)
  case deny(reason: String)
}
/// Observação do alvo e do estado num instante. Usada pela política, pelo cartão de confirmação e pela revalidação.
public struct TargetSnapshot: Equatable, Sendable {
  public var takenAt: Date
  public var frontmostApp: AppIdentity?          // bundleID + nome + pid
  public var targetPoint: ScreenPoint?           // nil para ações de teclado
  public var window: WindowInfo?                 // janela sob o ponto: windowID, ownerPID, bounds, título (se disponível)
  public var element: UIElementInfo?             // elemento AX sob o ponto: role, subrole, label, frame (nil se o app não expõe)
  public var focused: UIElementInfo?             // elemento focado (para teclado), com pid
  public var focusedElementIsSecure: Bool?       // nil = desconhecido (AX não respondeu); nunca tratar nil como "não seguro" na UI
  public var regionHash: [UInt8]?                // dHash 16×16 (32 bytes) de um recorte de 96×96 pt ao redor do alvo, sem cursor
  public var screenHash: [UInt8]?                // dHash 32×20 da tela, sem cursor e sem a barra de menus (80 bytes)
  public var userInterventionCounter: UInt64     // do InterventionMonitor (só intervenções classificadas; ver spec 07)
}
public struct AppIdentity: Equatable, Sendable, Codable { public var bundleID: String?; public var name: String; public var pid: Int32? }
public struct WindowInfo: Equatable, Sendable { public var windowID: UInt32; public var ownerPID: Int32; public var bounds: ScreenRect; public var title: String? }
public struct UIElementInfo: Equatable, Sendable { public var pid: Int32; public var role: String; public var subrole: String?; public var label: String?; public var frame: ScreenRect? }

public enum PolicyAction: Sendable, Equatable { case input(InputAction), openApplication(name: String, resolved: AppIdentity?) }

public struct PolicyEngine: Sendable {
  public init(config: PolicyConfig)
  public func evaluate(_ action: PolicyAction, snapshot: TargetSnapshot) -> PolicyDecision
  public static func isMutating(_ action: PolicyAction) -> Bool
}
public enum ConfirmationMode: String, Sendable, Codable { case all, riskyOnly }
public struct PolicyConfig: Equatable, Sendable, Codable {
  public var mode: ConfirmationMode              // PADRÃO: .all (confirmar toda ação mutante)
  public var blockedApps: [AppMatcher]
  public var highRiskApps: [AppMatcher]
  public var browserApps: [AppMatcher]
  public var dangerousChords: [String]           // em notação KeySpec normalizada
}
public struct AppMatcher: Equatable, Sendable, Codable { public var bundleID: String?; public var name: String? }
```
Regras, ordem, classificação de ações mutantes e limitações: [07-safety-privacy.md](07-safety-privacy.md#policyengine-defesa-em-profundidade). **A política não é garantia**: ela nega o que é sabidamente proibido e escolhe o nível de risco, mas não prevê o efeito de cliques e textos.

## Confirmação e aprovação

### Codificação canônica da ação (`CanonicalAction` v1)
Objetivo: garantir que a ação executada é **exatamente** a ação revisada. A igualdade é de bytes sobre uma codificação inequívoca de **todos** os parâmetros.

**Formato** (binário, big-endian):
```
magic "APCA" | version UInt8 = 1 | campos TLV na ordem fixa do tipo de ação
TLV = tag UInt8 | length UInt32 | value[length]
```
| Tipo de valor | Codificação do `value` |
|---|---|
| Nome do membro | UTF-8 do nome da API (`left_click`, `type`, …, ou `open_application`), sempre o 1º campo (tag 0x01) |
| Inteiro (coordenadas, `repeat`, `scroll_amount`, clique `count`) | Int64, 8 bytes |
| Número real (`duration`) | Padrão de bits IEEE-754 `Double` (UInt64, 8 bytes): `0.0` e `-0.0` são diferentes; NaN e ±∞ → `CanonicalEncodingError.nonFiniteNumber` (o decoder já os rejeita) |
| Texto (`type`, nome de app) | Bytes UTF-8 **exatamente** como recebidos, **sem normalização Unicode** (NFC ≠ NFD), sem trim e sem conversão de `\n`/`\r` |
| Opcional (`coordinate?`) | Presença explícita: o campo sempre existe; `value` = `0x00` (ausente) ou `0x01` + valor |
| Ponto | x Int64 + y Int64 (16 bytes) |
| Retângulo (`zoom`) | x0, y0, x1, y1 Int64 |
| Modificadores | Bitmask UInt8 em ordem fixa (shift=1, control=2, option=4, command=8, function=16) |
| Acorde (`key`, `hold_key`) | Keycode UInt16 (0xFFFF se só modificadores) + bitmask + string normalizada do KeySpec (TLV interno) |
| Botão / direção | Enum UInt8 fixo (left=0, right=1, middle=2; up=0, down=1, left=2, right=3) |
| `open_application` | Nome pedido (texto) + bundle ID resolvido (opcional) |

Regras:
- A ordem dos campos é fixa por tipo de ação e documentada no código. Toda nova propriedade exige um novo tag e o **incremento da versão**.
- Como cada valor tem tamanho explícito, não há ambiguidade de delimitadores: `type("a|b")` e uma ação com dois campos `a` e `b` nunca colidem.
- **Igualdade exata:** o dispatcher executa **a própria instância `token.action`** (não decodifica de novo a partir do `tool_use`) e, imediatamente antes de executar, confere `CanonicalAction.encode(actionToExecute).matches(token.canonicalAction)`. Uma falha → `InvalidationReason.actionMismatch`.
- **Sensibilidade:** a codificação contém o texto digitado e é tratada como segredo de memória: não é `Codable`; tem `description`/`debugDescription` redigidos; nunca entra em `SessionEvent`, logs, mensagens de erro, `tool_result`, crash logs, Settings ou disco; não é enviada à API. Após a execução ou a invalidação, `wipe()` sobrescreve o buffer e o token é descartado. O log registra só o `cardID` e o resultado da comparação (`match: true/false`).
```swift
public enum IntendedEffect: Equatable, Sendable {
  case known(String)                 // da tabela determinística (ex.: ⌘Q → "normalmente fecha o aplicativo Safari")
  case declaredByAgent(String)       // nota do modelo antes da ação; a UI rotula como "não verificado"
  case unknown                       // a UI mostra "Efeito não verificável"
}
public struct ConfirmationRequest: Equatable, Sendable {
  public var id: UUID
  public var action: PolicyAction                // a ação EXATA que será executada
  public var actionDescription: String           // completa; type mostra o texto inteiro
  public var targetDescription: String           // app, janela, elemento; ou "não identificado"
  public var effects: [IntendedEffect]           // pode ter known + declaredByAgent; vazio => [.unknown]
  public var uncertaintyNotes: [String]          // avisos de incerteza (navegador, AX ausente, Enter…)
  public var risk: RiskLevel
  public var reason: String                      // regra que disparou
  public var thumbnail: Data?                    // PNG da região do alvo com o marcador (só local, nunca enviado à API)
  public var snapshot: TargetSnapshot            // estado mostrado ao usuário
  public var timeout: Double                     // 60
}
public enum ConfirmationDecision: Sendable, Equatable { case allow, deny, timeout }

/// Emitido só quando o usuário permite. Vale para UMA execução da ação exata.
public struct ApprovalToken: Equatable, Sendable {
  public var requestID: UUID
  public var action: PolicyAction                // a ação revisada; é ESTA instância que será executada
  public var canonicalAction: CanonicalAction    // codificação canônica de `action` (sensível; só em memória)
  public var snapshot: TargetSnapshot
  public var approvedAt: Date
  public var consumed: Bool
}

/// Codificação canônica inequívoca de uma PolicyAction. SENSÍVEL: contém o texto de `type`.
/// Só em memória; nunca logada, persistida, enviada à API, exibida em erros ou em descrições.
public struct CanonicalAction: Equatable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
  public static func encode(_ action: PolicyAction) throws(CanonicalEncodingError) -> CanonicalAction
  public func matches(_ other: CanonicalAction) -> Bool   // igualdade exata byte a byte
  public mutating func wipe()                             // sobrescreve o buffer com zeros (melhor esforço)
  public var description: String { "CanonicalAction(<redacted>)" }
  public var debugDescription: String { "CanonicalAction(<redacted>)" }
  // armazenamento interno: [UInt8], privado; sem Codable, sem Hashable exposto
}
public enum CanonicalEncodingError: Error, Equatable { case nonFiniteNumber, invalidValue }

public enum RevalidationResult: Equatable, Sendable {
  case valid
  case invalid(reason: InvalidationReason)
}
public enum InvalidationReason: Equatable, Sendable {
  case actionMismatch, frontmostAppChanged, windowChanged, elementChanged, focusChanged,
       becameSecureField, regionChanged(distance: Int), screenChanged(distance: Int),
       userInteracted, expired, policyNowStricter, tokenAlreadyUsed
  public var message: String { get }             // texto pt-BR para UI e tool_result
}

public struct ApprovalValidator: Sendable {
  public init(thresholds: RevalidationThresholds, policy: PolicyEngine, clock: AgentClock)
  /// Compara o token com um snapshot novo, feito imediatamente antes de executar `action`.
  public func validate(token: ApprovalToken, action: PolicyAction, current: TargetSnapshot) -> RevalidationResult
}
public struct RevalidationThresholds: Equatable, Sendable {
  public var boundsTolerancePt: Double = 2
  public var regionHashMaxDistance: Int = 10     // de 256 bits
  public var screenHashMaxDistance: Int = 24     // de 640 bits
  public var approvalMaxAge: Double = 10
  public var snapshotMaxAge: Double = 90
}

/// Gera descrição, efeitos e avisos de incerteza a partir da ação + snapshot + nota do agente.
public struct ConfirmationComposer: Sendable {
  public func compose(action: PolicyAction, decision: PolicyDecision, snapshot: TargetSnapshot,
                      agentNote: String?, thumbnail: Data?, config: PolicyConfig) -> ConfirmationRequest
}
```
Regras do `ConfirmationComposer`:
- `effects` recebe `.known` só da tabela de efeitos conhecidos (acordes de `dangerousChords` + comuns: ⌘S salvar, ⌘N novo, ⌘C/⌘V copiar e colar, ⌘Z desfazer; `open_application`). Os textos dizem "normalmente…".
- `agentNote` não vazia → `.declaredByAgent(nota)`. Se não houver efeito, `[.unknown]`.
- `uncertaintyNotes` inclui, conforme o caso: app alvo em `browserApps` ("Em páginas web, um clique pode enviar formulários, publicar ou comprar"); `type` com `\n` ou `key` com Return/Enter ("Enter pode enviar ou confirmar"); `element == nil` ("Não foi possível identificar o elemento sob o ponto"); `focusedElementIsSecure == nil` em `type` ("Este app não informa se o campo é de senha"); ação de teclado sem `focused` ("Não foi possível identificar onde o texto será digitado").
- Nunca formular um efeito como certo.

## Ports (protocolos)
```swift
/// Porta neutra de provedor (ADR-0006, spec 11). O core nunca vê JSON de provedor.
public protocol LLMProviding: Sendable {
  var descriptor: ProviderDescriptor { get }
  func send(_ request: AgentRequest) async throws -> AgentResponse
}
public struct ProviderDescriptor: Equatable, Sendable {
  public var id: ProviderID                    // .anthropic (MVP); .openAI e .local só após T22–T25
  public var model: String
  public var supportsSingleActionPerTurn: Bool // Anthropic: true (disable_parallel_tool_use)
}
public enum ProviderID: String, Codable, Sendable { case anthropic, openAI, local }
public protocol ScreenPerceiving: Sendable {
  func capture() async throws -> Screenshot
  func zoom(region: PixelRect, in geometry: DisplayGeometry) async throws -> Screenshot // coordenadas de saída seguem no espaço da captura completa
}
public protocol InputActuating: Sendable {
  /// Retorna texto opcional para o tool_result (ex.: "[x, y]"); lança em falha.
  func perform(_ action: InputAction, geometry: DisplayGeometry) async throws -> String?
  func cancelAll() async          // marca cancelamento e solta teclas/botões
  func resetCancellation() async
}
public protocol ContextProviding: Sendable {
  /// Observação completa do alvo (app, janela, elemento AX, foco do app alvo, hashes sem cursor e sem janelas do AeroPilot, contador de intervenções).
  /// Hashes e miniatura usam captura local (não enviada à API); respeitam a regra de app bloqueado.
  func snapshot(target: ScreenPoint?, includeHashes: Bool) async -> TargetSnapshot
  func thumbnail(around target: ScreenPoint?, size: PointSize) async -> Data?   // PNG com marcador em cruz
}
/// Estado da própria UI do AeroPilot, necessário para restaurar o estado esperado antes de executar (spec 07, passo 4).
public protocol OwnUIControlling: Sendable {
  func dismissCard(_ cardID: UUID) async
  func isAeroPilotActive() async -> Bool
  func relinquishActivation() async                          // NSApp.hide(nil); nunca ativa outro app
  func ownMouseAcceptingWindow(at point: ScreenPoint) async -> Bool // overlay (click-through) não conta
  func placePanel(avoiding target: ScreenPoint?) async
}

/// Implementado pelo InterventionMonitor (MacPlatform), que traduz NSEvent/hotkeys/AXPress em UserInputEvent
/// e delega a decisão ao UserInputClassifier (AgentCore).
public protocol InterventionMonitoring: Sendable {
  var userInterventionCounter: UInt64 { get }
  var isAvailable: Bool { get }                                  // false => nenhuma aprovação possível (C9)
  func beginCard(_ card: CardContext) async                     // ativa a classificação para um cardID
  func endCard(_ cardID: UUID) async                            // após o passo 5 (revalidação)
  func verifiedDecision(cardID: UUID, eventNumber: Int?) async -> CardDecision? // nil = gesto não comprovado
}

public struct CardContext: Equatable, Sendable { public var cardID: UUID; public var presentedAt: Date; public var allowEnabledAt: Date }
public enum CardDecision: Equatable, Sendable { case allow, deny }

public enum InputSource: Equatable, Sendable { case global, local, carbonHotkey(HotkeyID), accessibility }
public enum HotkeyID: String, Sendable { case cardAllow, cardDeny, stop, summon, pushToTalk }
public enum WindowRole: Equatable, Sendable { case card(UUID), panel, menu, settings, unknown }
public enum ControlRole: Equatable, Sendable { case allowButton, denyButton, other }
public struct UserInputEvent: Equatable, Sendable {
  public var timestamp: Date
  public var eventNumber: Int?
  public var kind: InputKind                   // mouseDown/Up(button), keyDown/Up, flagsChanged, scroll, drag, mouseMoved, axPress
  public var source: InputSource
  public var windowRole: WindowRole?           // nil para eventos globais
  public var control: ControlRole?
  public var controlEnabled: Bool?
  public var isSynthetic: Bool                 // eventSourceUserData == 0xAE60
  public var keyCode: UInt16?
  public var modifiers: Set<Modifier>
}
public enum Classification: Equatable, Sendable {
  case ignored, decision(CardDecision, cardID: UUID), stop, intervention(reason: String)
}
/// Puro e determinístico; regras C1–C9 da spec 07. Mantém estado (par down/up, flags pendentes).
public struct UserInputClassifier: Sendable {
  public init(card: CardContext?)
  public mutating func classify(_ event: UserInputEvent) -> Classification
}
public protocol UserInteracting: Sendable {
  func confirm(_ request: ConfirmationRequest) async -> ConfirmationDecision    // .allow | .deny | .timeout
  func ask(_ question: AskRequest) async -> AskOutcome                          // .answer(String) | .timeout | .denied
}
public protocol AppLaunching: Sendable {
  func resolve(name: String) async -> AppIdentity?
  func open(_ app: AppIdentity) async throws
}
public protocol SessionRecording: Sendable { func record(_ event: SessionEvent) async }
public protocol AgentClock: Sendable {
  var now: Date { get }
  func sleep(seconds: Double) async throws
}
```
`ConfirmationRequest`: ver [Confirmação e aprovação](#confirmação-e-aprovação). A UI devolve só a decisão; quem cria e consome o `ApprovalToken` é o `ToolDispatcher`, nunca a UI.
`AskRequest { question: String; kind: .clarification | .confirmation; details: String? }`.

## AgentLoop (API pública)
```swift
public actor AgentLoop {
  public init(llm: LLMProviding, screen: ScreenPerceiving, actuator: InputActuating,
              context: ContextProviding, user: UserInteracting, launcher: AppLaunching,
              recorder: SessionRecording, clock: AgentClock, policy: PolicyEngine,
              interventions: InterventionMonitoring, ownUI: OwnUIControlling,
              validator: ApprovalValidator, composer: ConfirmationComposer,
              config: AgentConfig, promptProvider: PromptProviding)
  public nonisolated var events: AsyncStream<AgentEvent> { get }
  public var state: AgentState { get }
  public func submit(_ text: String)     // inicia ou continua
  public func stop() async
  public func pauseForTakeover()
  public func resume()
  public func newConversation()
  public func updateConfig(_ config: AgentConfig)
}

public enum AgentEvent: Sendable {
  case stateChanged(AgentState)
  case progress(String)                  // SÓ blocos `text` do modelo; nunca conteúdo de thinking
  case action(ActionRecord)              // descrição humana, decisão de política, resultado
  case usage(UsageSnapshot)              // tokens por categoria, custo estimado, passos, duração
  case finished(TaskSummary)
}
public struct AgentConfig: Equatable, Sendable {
  public var provider: ProviderID        // .anthropic
  public var model: String               // "claude-sonnet-5-5"
  public var effort: String              // "low" | "medium" | "high" | "xhigh" | "max"
  public var maxSteps: Int               // 50
  public var maxDuration: Double         // 600
  public var maxOutputTokens: Int        // 200_000
  public var maxTokensPerResponse: Int   // 16_000
  public var settleDelay: Double         // 0.3
  public var confirmationTimeout: Double // 60
  public var askTimeout: Double          // 120
  public var image: ImageConfig          // maxEdge 1568, maxTokens 1568, format .jpeg(quality 0.8)
  public var betas: BetaFlags            // serverFallback: D7 (sem betas de exibição de thinking)
  public var costCapUSD: Decimal?        // 2.00; nil = desligado (D11)
  public var prices: PriceTable          // estimativa; ver Uso e custo
}
```

## Provedores, modelos, uso e custo (AgentCore)
Requisitos: [spec 11](11-providers-models-cost.md) §5–§7.
```swift
/// Tipos neutros produzidos pelo adaptador a partir da resposta do provedor.
public struct AgentResponse: Sendable {
  public var items: [TurnItem]           // em ordem
  public var stop: StopKind              // .endTurn, .toolUse, .maxTokens, .pauseTurn, .refusal(category: String?)
  public var usage: UsageRecord?         // nil se o provedor não informar
  public var opaque: OpaqueTurn          // blocos do provedor (thinking/signature/unknown) para reenvio intacto
}
public enum TurnItem: Sendable {
  case text(String)                                    // única fonte de nota/progresso
  case action(callID: String, ProposedAction)
  case unsupported(callID: String, description: String) // ação do provedor sem mapeamento → erro explícito, nunca aproximação
}
public enum ProposedAction: Equatable, Sendable {
  case input(InputAction)                              // os 17 membros
  case askUser(AskRequest)
  case openApplication(name: String)
}
public struct UsageRecord: Equatable, Sendable, Codable {
  public var model: String
  public var inputTokens: Int
  public var outputTokens: Int                         // inclui thinking
  public var cacheCreationInputTokens: Int
  public var cacheReadInputTokens: Int
}
public struct ModelPrice: Equatable, Sendable, Codable {   // USD por milhão de tokens
  public var input: Decimal; public var output: Decimal
  public var cacheRead: Decimal; public var cacheWrite5m: Decimal
  public var tier: ClosedRange<Int>?                      // ex.: Haiku 5.5 até 100k tokens de prompt
}
public struct PriceTable: Equatable, Sendable, Codable {
  public var sourceURL: URL                               // página de preços consultada
  public var retrievedAt: Date                            // 2026-12-22 nos padrões
  public var prices: [String: [ModelPrice]]               // por id de modelo
}
public enum CostEstimate: Equatable, Sendable { case usd(Decimal), unknown }  // nunca 0 por falta de preço
public struct UsageMeter: Sendable {                      // puro; acumula por tarefa
  public init(prices: PriceTable)
  public mutating func add(_ record: UsageRecord) -> CostEstimate
  public var total: UsageRecord { get }
  public var estimatedCost: CostEstimate { get }
}
public struct UsageSnapshot: Equatable, Sendable { public var task: UsageRecord; public var cost: CostEstimate; public var steps: Int; public var duration: Double }

/// Compatibilidade de modelo (spec 11 §5). Implementado no adaptador; disparado só pelo usuário.
public protocol ModelCatalog: Sendable {
  func listModels() async throws -> [ModelInfo]                        // GET /v1/models
  func probe(model: String) async throws -> ModelProbeResult           // requisição mínima com o toolset
  func estimatedProbeCost(model: String) -> CostEstimate
}
public struct ModelInfo: Equatable, Sendable, Codable { public var id: String; public var displayName: String; public var supportsVision: Bool? }
public enum ModelProbeResult: Equatable, Sendable, Codable { case compatible(checkedAt: Date), incompatible(reason: String), failed(reason: String) }
```
Regras:
- O adaptador Anthropic (`AnthropicLLMProvider`, target `AnthropicClient`) é o único lugar que conhece `toolset_name`, `tool_use_id`, blocos `thinking` e o formato de `usage`. O core monta resultados neutros (`ToolOutcome`), e o adaptador os traduz.
- `UsageMeter` arredonda só na exibição (2 casas para US$ ≥ 0,01; "< US$ 0,01" abaixo disso); usa a faixa de preço pelo tamanho do prompt de cada requisição.
- **Teto por tarefa:** se `costCapUSD` não for nil e o custo estimado acumulado ≥ teto, o loop não envia nova requisição e encerra com `TaskSummary.reason = .costCapReached`. Com `CostEstimate.unknown`, o teto não dispara; a UI avisa "custo desconhecido, teto inativo".
- Trocar `provider` ou `model` com conversa ativa chama `newConversation()`.

## Wire types (AnthropicClient)
Codable fiéis à API, isolados no target `AnthropicClient`; o adaptador `AnthropicLLMProvider` converte para `AgentRequest`/`AgentResponse` do core.

- `MessagesRequest { model, max_tokens, system: [TextBlock], tools: [ToolDefinition], tool_choice, thinking, output_config, messages, fallbacks? }`
- `ToolDefinition`: enum com `.computerToolset(configs:, cacheControl:)` (serializa `{"type":"computer_toolset_20260801", …}` sem `name`) e `.custom(name:, description:, inputSchema: JSONValue, strict: Bool)`.
- `ContentBlock` (enum, decodificação por `type`): `text`, `image`, `thinking` (com `thinking` e `signature`), `redacted_thinking`, `tool_use` (`id`, `name`, `input: JSONValue`, `toolset_name?`), `tool_result` (`tool_use_id`, `toolset_name?`, `is_error?`, `content: .string | [ContentBlock]`), `unknown(JSONValue)` (preserva o JSON bruto para reenviar intacto).
- `MessagesResponse { id, model, role, content: [ContentBlock], stop_reason, stop_details?, usage }`.
- A decodificação ignora campos desconhecidos; a codificação usa chaves ordenadas.

**Implementação (F0.2).** `ContentBlock` tem os casos `text(TextBlock)`, `image(ImageBlock)`, `thinking(RawBlock)`, `redactedThinking(RawBlock)`, `toolUse(ToolUseBlock)`, `toolResult(ToolResultBlock)` e `unknown(JSONValue)`. `RawBlock` guarda o objeto JSON **bruto** (`JSONValue`) e o reemite sem alteração; a equivalência é estrutural e textual com chaves ordenadas (não é cópia dos bytes recebidos: números inteiros passam por `Double`, o que é exato até 2^53). As mensagens são `WireMessage { role, content: [ContentBlock] }`; `MessagesResponse.stopReason` é `String?` (valor desconhecido é decidido pelo adaptador). `WireCoding.makeEncoder()` usa `.sortedKeys` e `.withoutEscapingSlashes`. Não entram na F0.2: `APIErrorBody`, wire de `GET /v1/models` e `RequestBuilder` (F0.3/T04 completo).

`AgentRequest`/`AgentResponse` no core podem reutilizar esses tipos via um módulo compartilhado ou duplicar o mínimo; a escolha fica com o executor, que deve registrá-la em `02-architecture.md`. Recomendação: o core define `ConversationMessage`/`Block` próprios (subset), e o adaptador traduz; blocos opacos (`thinking`, `unknown`) são carregados como `JSONValue` para garantir reenvio byte-equivalente.

## Ferramentas próprias
### `ask_user`
```json
{
  "name": "ask_user",
  "description": "Faz uma pergunta ao usuário e espera a resposta. Use para esclarecer pedidos ambíguos e para pedir confirmação antes de ações consequentes ou difíceis de desfazer (enviar, comprar, apagar, publicar, aceitar termos, alterar configurações do sistema). A resposta chega como texto; se o usuário não responder ou negar, isso será informado.",
  "strict": true,
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type": "string", "description": "Pergunta curta e objetiva, em português."},
      "kind": {"type": "string", "enum": ["clarification", "confirmation"]},
      "details": {"type": ["string", "null"], "description": "Contexto adicional, por exemplo exatamente o que será enviado ou apagado."}
    },
    "required": ["question", "kind", "details"],
    "additionalProperties": false
  }
}
```
Resultados: `"Resposta do usuário: <texto>"`; para `kind: confirmation`, os botões são Permitir/Negar e o resultado é `"Confirmado pelo usuário."` ou `"Negado pelo usuário."`; timeout → `"Sem resposta (timeout)."`.

### `open_application`
```json
{
  "name": "open_application",
  "description": "Abre (ou traz para frente) um aplicativo do Mac pelo nome, por exemplo \"TextEdit\", \"Safari\", \"Notas\". Mais rápido e confiável que clicar no Dock ou usar o Spotlight.",
  "strict": true,
  "input_schema": {
    "type": "object",
    "properties": {"name": {"type": "string", "description": "Nome do aplicativo como aparece no Finder."}},
    "required": ["name"],
    "additionalProperties": false
  }
}
```
Resolução: `NSWorkspace.shared.urlForApplication(withBundleIdentifier:)` para nomes conhecidos (tabela pequena de aliases pt/en: "Notas"→`com.apple.Notes`, "Calculadora"→`com.apple.calculator`, "Ajustes do Sistema"→`com.apple.systempreferences`), senão busca por nome em `/Applications`, `/System/Applications` e `~/Applications`. Não encontrado → `is_error` "Aplicativo não encontrado: <nome>". Passa pela política (bloqueado → deny). Sucesso → `"OK"`, e a captura é anexada após 1 s (o settle de apps é maior).

## Settings (persistidos em UserDefaults, chave `settings.v1`, JSON)
| Campo | Tipo | Padrão |
|---|---|---|
| `provider` | `anthropic` | `anthropic` (únicos outros valores só após T23/T25) |
| `model` | String | `claude-sonnet-5-5` |
| `modelProbes` | `[String: ModelProbeResult]` | vazio; preenchido pelo botão "Testar modelo" |
| `cost.capPerTaskUSD` | Decimal? | `2.00` (D11; `null` desliga) |
| `cost.monthlyAlertUSD` | Decimal? | `null` |
| `cost.prices` | `PriceTable` | valores da spec 11 §2.1, `retrievedAt` 2026-12-22 |
| `effort` | String | `medium` |
| `confirmationMode` | `all` \| `riskyOnly` | **`all`** (mudar para `riskyOnly` exige aviso + checkbox; ver spec 07) |
| `confirmation.allowDelay` | Double | 1.0 |
| `revalidation` | `RevalidationThresholds` | 2 pt / 10 / 24 bits / 10 s / 90 s |
| `blockedApps`, `highRiskApps` | `[AppMatcher]` | ver spec 07 |
| `hotkeys.summon` / `.stop` / `.pushToTalk` | KeySpec string | `ctrl+alt+space` / `ctrl+alt+super+period` / `ctrl+alt+v` |
| `voice.locale` | String | `pt-BR` |
| `voice.autoSend` | Bool | `false` |
| `logging.enabled` | Bool | `true` |
| `logging.retentionDays` | Int | 7 |
| `debug.saveScreenshots` | Bool | `false` |
| `dryRun` | Bool | `false` (forçado `true` até concluir o onboarding) |
| `limits` | maxSteps/maxDuration/maxOutputTokens | 50 / 600 / 200000 |
| `image` | maxEdge/maxTokens/format/quality | 1568 / 1568 / jpeg / 0.8 |
| `betas.serverFallback` | Bool | conforme D7 |
| `onboardingCompleted` | Bool | `false` |

API key: Keychain, serviço `dev.aeropilot.app`, conta `anthropic-api-key`, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.

## Formato do log (JSONL)
Arquivo por sessão: `~/Library/Application Support/AeroPilot/sessions/<ISO8601>-<uuid8>.jsonl`. Uma linha por evento:
```json
{"ts":"2026-12-22T14:03:11.204Z","session":"…","type":"task_started","text":"abra o TextEdit…","provider":"anthropic","model":"claude-sonnet-5-5","effort":"medium","dryRun":false}
{"ts":"…","type":"api_call","step":1,"latencyMs":4210,"inputTokens":6311,"outputTokens":318,"cacheCreationTokens":5120,"cacheReadTokens":0,"estimatedCostUSD":"0.0219","priceTableDate":"2026-12-22","stopReason":"tool_use"}
{"ts":"…","type":"action","step":1,"member":"left_click","input":{"coordinate":[412,230]},"app":"TextEdit","policy":"allow","result":"ok","latencyMs":12}
{"ts":"…","type":"action","step":2,"member":"type","input":{"text":"Olá, equipe…(40)"},"app":"TextEdit","policy":"allow","result":"ok"}
{"ts":"…","type":"confirmation","step":5,"cardID":"…","description":"Pressionar ⌘Q em Safari","target":"Safari — janela 'Example'","effects":["known"],"risk":"high","decision":"deny","gesture":"carbonHotkey"}
{"ts":"…","type":"confirmation","step":6,"cardID":"…","description":"Clicar em (612, 402) em Safari","target":"botão 'Enviar'","effects":["declaredByAgent"],"uncertainty":["web"],"risk":"medium","decision":"allow","gesture":"click","decisionMs":3400}
{"ts":"…","type":"revalidation","step":6,"cardID":"…","result":"invalid","reason":"userInteracted","regionDistance":2,"screenDistance":5,"latencyMs":118}
{"ts":"…","type":"intervention","cardID":"…","rule":"C6","source":"local","detail":"clique fora dos botões do cartão"}
{"ts":"…","type":"settings_changed","field":"confirmationMode","from":"all","to":"riskyOnly","warningAcknowledged":true}
{"ts":"…","type":"capture","step":3,"latencyMs":143,"imageSize":[1389,868],"bytes":201345}
{"ts":"…","type":"task_finished","state":"completed","steps":7,"durationMs":48120,"inputTokens":61200,"outputTokens":2210,"cacheReadTokens":38400,"estimatedCostUSD":"0.0731"}
{"ts":"…","type":"model_probe","model":"claude-sonnet-5-5","result":"compatible","inputTokens":4702,"estimatedCostUSD":"0.0099"}
```
Redação: `type.text` truncado em 40 caracteres com o total entre parênteses; em app de alto risco ou campo seguro, substituído por `"<omitido>"`. Nunca há imagens, base64, API key ou headers. Respostas do usuário em `ask_user` são truncadas em 80 caracteres. A **codificação canônica** de ações (`CanonicalAction`) nunca é registrada: o evento `revalidation` traz só `cardID`, `result`, `reason` e `match: true|false`.
