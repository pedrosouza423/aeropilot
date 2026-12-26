# 02 — Arquitetura

## Visão de componentes
```mermaid
flowchart LR
  subgraph App[AeroPilotApp: UI e composição]
    MB[MenuBarExtra] --> CP[CommandPanel]
    CP --> CV[Confirmation/Ask views]
    OB[Onboarding] ; ST[Settings] ; OV[ControlOverlay]
  end
  subgraph Core[AgentCore: puro Swift]
    AL[AgentLoop + StateMachine] --> TD[ToolDispatcher]
    TD --> PE[PolicyEngine]
    TD --> CM[CoordinateMapper]
    KS[KeySpec]
  end
  subgraph AC[AnthropicClient]
    HC[AnthropicHTTPClient] --> WT[Wire types]
  end
  subgraph MP[MacPlatform: adaptadores]
    SC[ScreenCaptureKitCapturer]
    IA[CGEventActuator / DryRunActuator]
    CTX[ContextProvider + FocusInspector]
    HK[HotkeyService] ; TM[TakeoverMonitor + InterventionMonitor]
    PS[PermissionsService] ; KC[KeychainStore] ; LG[SessionLogStore] ; LA[AppLauncher]
  end
  VI[VoiceInput]
  CP -->|submit/stop/resume| AL
  AL -->|AgentEvent stream| CP
  AL -->|LLMProviding| HC
  TD -->|ScreenPerceiving| SC
  TD -->|InputActuating| IA
  PE -->|ContextProviding| CTX
  TD -->|snapshots S0/S1 + ApprovalValidator| CTX
  TD -->|InterventionMonitoring| TM
  TD -->|UserInteracting| CV
  TD -->|AppLaunching| LA
  AL -->|SessionRecording| LG
  HK --> AL ; TM --> AL ; VI --> CP
```

## Módulos (targets SwiftPM)
| Target | Tipo | Depende de | Responsabilidade |
|---|---|---|---|
| `AgentCore` | library | Foundation | Tipos de domínio, ports (protocolos), `AgentLoop`, `AgentStateMachine`, `ToolDispatcher`, `PolicyEngine`, `KeySpec`, `ImageSizing`, `CoordinateMapper`, prompt builder |
| `AnthropicClient` | library | Foundation, AgentCore | Wire types Codable, `AnthropicHTTPClient`, adaptador `AnthropicLLMProvider: LLMProviding` (traduz para os tipos neutros `TurnItem`/`ProposedAction`/`UsageRecord`) e `AnthropicModelCatalog: ModelCatalog` (Models API + teste de compatibilidade) |
| `MacPlatform` | library | AgentCore, AppKit, ScreenCaptureKit, CoreGraphics, ApplicationServices, Carbon, Security | Implementações concretas dos ports e serviços de sistema |
| `VoiceInput` | library | Speech, AVFoundation | `SpeechRecognizer` push-to-talk |
| `AeroPilotApp` | executable | todos | UI SwiftUI/AppKit, composição (injeção de dependências), ciclo de vida |
| `AgentCoreTests` | test | AgentCore | Unitários + integração do loop com fakes |
| `AnthropicClientTests` | test | AnthropicClient | Golden JSON + stub HTTP |
| `MacPlatformTests` | test | MacPlatform | Só a lógica pura (ex.: redação do log, montagem de eventos sem postar) |

**Regra de dependência:** o `AgentCore` não conhece AppKit, rede ou sistema. Toda E/S entra por protocolos (ver [04-interfaces.md](04-interfaces.md)), então o loop inteiro roda em testes com fakes.

`Package.swift`: `platforms: [.macOS(.v14)]`, `swiftLanguageModes: [.v6]`. O executável usa `@main struct AeroPilotApp: App` com `MenuBarExtra`. Recursos (`Resources/Prompts/*.md`, `Localizable.xcstrings` ou `.strings`) via `resources: [.process(...)]` nos targets certos.

## Bundle e assinatura
`scripts/bundle.sh`:
1. `swift build -c release` (ou `debug` com `--debug`).
2. Monta `build/AeroPilot.app/Contents/{MacOS,Resources}` copiando o binário, `Resources/Info.plist` e os bundles de recursos do SwiftPM (`*.bundle`).
3. Assina com `codesign --force --options runtime --entitlements Resources/AeroPilot.entitlements --sign "$AEROPILOT_SIGN_IDENTITY"`. O padrão é `"AeroPilot Dev"`; se a identidade não existir, cai para `-` (ad-hoc) e imprime um aviso de que as permissões TCC precisarão ser reconcedidas a cada build.
4. Imprime o caminho final.

`Info.plist`: `CFBundleIdentifier = dev.aeropilot.app`, `CFBundleName = AeroPilot`, `LSUIElement = true`, `LSMinimumSystemVersion = 14.0`, `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` (textos em pt-BR explicando o push-to-talk).
Entitlements: nenhum sandbox (o App Sandbox impede CGEvent e AX); `com.apple.security.device.audio-input = true`.

Instrução manual (documentar em T00): criar o certificado "AeroPilot Dev" em Acesso às Chaves → Assistente de Certificado → Criar um Certificado → tipo "Assinatura de Código", autoassinado.

## Fluxo de um passo
```mermaid
sequenceDiagram
  participant UI as CommandPanel
  participant L as AgentLoop
  participant API as LLMProviding
  participant D as ToolDispatcher
  participant P as PolicyEngine
  participant U as UserInteracting
  participant A as InputActuating
  participant S as ScreenPerceiving
  UI->>L: submit("…")
  L->>S: capture() (captura inicial anexada ao 1º user message)
  loop até end_turn / limite / stop
    L->>API: send(request)
    API-->>L: response (thinking, text, tool_use…)
    L-->>UI: AgentEvent.progress (só blocos text)
    alt stop_reason == tool_use
      L->>D: dispatch(toolUses)
      loop cada tool_use em ordem (uma ação por vez; no modo padrão o modelo envia 1 por turno)
        D->>S: snapshot S0 (sem cursor, sem janelas do AeroPilot)
        D->>P: evaluate(action, S0)
        alt confirm (padrão: toda ação mutante)
          D->>U: confirm(request de UMA ação: ação, alvo, miniatura, efeito/incerteza)
          U-->>D: allow (gesto comprovado) / deny / timeout
          D->>D: restaurar UI esperada, snapshot S1, ApprovalValidator(token, S1)
          alt inválido
            D-->>L: erro "Aprovação invalidada…" + resto Not executed + captura nova
          end
        end
        D->>A: perform(ação revisada)  (ou S.capture/zoom)
        D-->>UI: AgentEvent.action
      end
      D-->>L: [tool_result] (+ captura anexada se necessário)
    else end_turn
      L-->>UI: completed(resumo)
    end
  end
```

## Concorrência
- `AgentLoop` é um `actor`. A tarefa em execução é uma `Task` guardada pelo loop; `stop()` chama `task.cancel()` e marca a flag atômica do atuador.
- O `CGEventActuator` é um `actor`. A flag `isCancelled` fica em `Synchronization.Atomic<Bool>` (ou equivalente com lock) para ser lida antes de cada evento.
- A UI observa `AsyncStream<AgentEvent>` no `@MainActor`.
- `UserInteracting` é implementado por um `@MainActor` coordinator que usa `CheckedContinuation` com timeout (via `Clock`).
- Hotkeys e o TakeoverMonitor chegam no main thread e chamam `await loop.stop()` / `loop.pause()`.

## Composição (AeroPilotApp)
Um `AppEnvironment` cria as instâncias concretas: o provedor conforme `Settings.provider` (no MVP, só `AnthropicLLMProvider(client:)`), `ScreenCaptureKitCapturer`, `CGEventActuator` ou `DryRunActuator` (conforme Settings/onboarding), `ContextProvider`, `PolicyEngine(settings:)`, `SessionLogStore`, `PanelInteractionCoordinator`. Em seguida injeta tudo no `AgentLoop`. Trocar para dry-run reconstrói só o atuador.

## Camada de provedores e custo
Decisão: [ADR-0006](../adr/0006-provedores-modelos-e-custo.md); requisitos: [spec 11](11-providers-models-cost.md).

- O `AgentCore` define a porta `LLMProviding` e os tipos neutros (`AgentRequest`, `AgentResponse`, `TurnItem`, `ProposedAction`, `UsageRecord`), além de `UsageMeter`, `PriceTable` e `CostEstimate`, todos puros e testáveis.
- **Escolha (F0.2):** o core define `ConversationMessage`/`Block`/`ToolOutcome`/`AgentRequest` **próprios** e mínimos (texto, imagem, resultado de ferramenta e turno do assistente opaco como `OpaqueTurn { raw: JSONValue }`); os wire types Codable ficam só no `AnthropicClient`, e o adaptador traduz entre os dois (T04/F0.3). Nada de `toolset_name` ou `tool_use_id` no core: o `callID` neutro é o `tool_use_id` do adaptador. A forma exata de `AgentRequest` não estava na spec 04; fica registrada em `Sources/AgentCore/Provider.swift` e pode ser ampliada nas próximas etapas.
- Cada provedor fica no **próprio target** (`AnthropicClient` no MVP). Um futuro `OpenAIClient` ou `LocalModelClient` só nasce depois do spike correspondente (T22/T24) e de um ADR, se exigir dependência externa.
- O `ToolDispatcher`, a `PolicyEngine`, a confirmação e a revalidação não sabem qual provedor está ativo. Isso é exigência de segurança: nenhum adaptador pode contornar a spec 07.
- O `AgentLoop` alimenta o `UsageMeter` com cada `UsageRecord`, aplica o teto de custo e emite `AgentEvent.usage`. A persistência dos totais diários e mensais fica no `UsageStore` (MacPlatform; JSON em `~/Library/Application Support/AeroPilot/usage.json`, só contagens e estimativas, sem conteúdo).

```mermaid
flowchart LR
  AL[AgentLoop] -->|AgentRequest| P{{LLMProviding}}
  P --> A[AnthropicLLMProvider<br/>MVP]
  P -.-> O[OpenAI adapter<br/>T23, condicional]
  P -.-> L[Local adapter<br/>T25, experimental]
  A -->|AgentResponse + UsageRecord| AL
  AL --> UM[UsageMeter] --> US[UsageStore]
  ST[Settings: provedor, modelo, preços, teto] --> AL
```
