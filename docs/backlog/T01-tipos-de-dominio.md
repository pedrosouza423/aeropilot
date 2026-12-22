# T01 — Tipos de domínio e ports

**Depende de:** T00 · **RFs:** base para todos · **Specs:** [04-interfaces.md](../specs/04-interfaces.md) (todas as seções de tipos e ports), [03-agent-loop.md](../specs/03-agent-loop.md#estados) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Definir no `AgentCore` todos os tipos e protocolos do contrato, **sem implementação de lógica** (exceto `Equatable`/`Codable`/`Sendable` e inicializadores). As tarefas seguintes preenchem a lógica.

## Arquivos (em `Sources/AgentCore/`)
- `Geometry.swift`: `PixelPoint`, `PixelSize`, `PixelRect`, `ScreenPoint`, `PointSize`, `ScreenRect`, `DisplayGeometry`.
- `Screenshot.swift`: `Screenshot`.
- `InputAction.swift`: `InputAction`, `MouseButton`, `Modifier`, `ScrollDirection`, `KeyChord` (tipo vazio; o parser vem em T02), `ToolInputError`.
- `JSONValue.swift`: enum Codable genérico.
- `Policy.swift`: `RiskLevel`, `PolicyDecision`, `PolicyAction`, `ConfirmationMode` (**padrão `.all`**), `PolicyConfig` (com valores padrão da spec 07), `AppMatcher`, `AppIdentity`.
- `Snapshot.swift`: `TargetSnapshot`, `WindowInfo`, `UIElementInfo`.
- `Confirmation.swift`: `IntendedEffect`, `ConfirmationRequest`, `ConfirmationDecision`, `ApprovalToken`, `RevalidationResult`, `InvalidationReason` (com `message` em pt-BR), `RevalidationThresholds`, `AskRequest`, `AskOutcome`.
- `UserInput.swift`: `UserInputEvent`, `InputSource`, `HotkeyID`, `WindowRole`, `ControlRole`, `InputKind`, `CardContext`, `CardDecision`, `Classification`.
- `Ports.swift`: `LLMProviding`, `ScreenPerceiving`, `InputActuating`, `ContextProviding`, `UserInteracting`, `AppLaunching`, `SessionRecording`, `AgentClock`, `InterventionMonitoring`, `OwnUIControlling`, `PromptProviding`.
- `AgentState.swift`: `AgentState`, `RunPhase`, `PauseReason`, `CompletionReason`, `LimitKind`, `AgentFailure`, `AgentEvent`, `ActionRecord`, `UsageSnapshot`, `TaskSummary`, `AgentConfig` (padrões da spec 04), `ImageConfig`, `BetaFlags`, `SessionEvent`.
- `AgentRequest.swift`: `AgentRequest`, `AgentResponse`, `ConversationMessage`, `Block` (subset do core, com blocos opacos em `JSONValue`; ver spec 04 §Wire types). Registre a escolha em `02-architecture.md`.

## Especificação
- Tudo `public`, `Sendable`; `Equatable` onde a spec indica.
- `InvalidationReason.message` em pt-BR, ex.: `.userInteracted` → "houve outra interação sua com o computador".
- Valores padrão de `PolicyConfig.default` iguais às listas da spec 07 (bloqueados, alto risco, navegadores, acordes perigosos).

## Critérios de aceite
- [ ] Compila sem warnings; `AgentCore` importa só `Foundation`.
- [ ] `PolicyConfig.default.mode == .all`.
- [ ] Todos os nomes e assinaturas batem com a spec 04 (divergências registradas no CHANGELOG).

## Testes
- `DomainTypesTests`: ida e volta de `Codable` para `JSONValue`, `PolicyConfig` e `AppIdentity`; igualdade de `InputAction`; `PolicyConfig.default` contém as listas e o modo esperados; toda `InvalidationReason` tem `message` não vazia.

## Complemento: provedores e custo ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
Especificação: spec 04, seção [Provedores, modelos, uso e custo](../specs/04-interfaces.md#provedores-modelos-uso-e-custo-agentcore); [spec 11](../specs/11-providers-models-cost.md) §5–§6.
- Definir em `AgentCore`: `ProviderID`, `ProviderDescriptor`, `LLMProviding` (com `descriptor`), `AgentResponse` neutro (`TurnItem`, `ProposedAction`, `StopKind`, `OpaqueTurn`), `UsageRecord`, `ModelPrice`, `PriceTable`, `CostEstimate`, `UsageSnapshot`, `ModelCatalog`, `ModelInfo`, `ModelProbeResult`; `AgentConfig.provider`, `costCapUSD` e `prices`.
- `UsageMeter` é implementado no T13; aqui só os tipos.

- [ ] Tipos neutros compilam sem nenhuma referência a nomes de campo da Anthropic (`toolset_name`, `tool_use_id`).
- [ ] `PriceTable` padrão com os valores da spec 11 §2.1, `retrievedAt` 2026-12-22 e URL da fonte.
- Testes: `Codable` de ida e volta para `UsageRecord`, `PriceTable` e `ModelProbeResult`; `Decimal` preserva 4 casas.

## Fora do escopo
Qualquer lógica de política, parsing, mapeamento, loop ou UI.
