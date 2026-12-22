# T12 — ToolDispatcher (confirmação por ação + revalidação)

**Depende de:** T04, T10, T11 · **RFs:** RF04, RF05, RF06, RF07 · **Specs:** [03-agent-loop.md](../specs/03-agent-loop.md) (Resposta, Mensagem de resultados, transições de confirmação), [07-safety-privacy.md](../specs/07-safety-privacy.md#sequência-de-confirmação-e-revalidação), [09-testing.md](../specs/09-testing.md)

## Objetivo
Processar os `tool_use` de uma resposta **em ordem, uma ação por vez**, aplicando política, observação fresca, cartão (quando exigido), revalidação e execução, e produzir os `tool_result` corretos.

## Arquivos
- `Sources/AgentCore/ToolDispatcher.swift` (+ `DispatchResult`, `ActionRecord`)
- `Sources/AgentCore/AgentNoteExtractor.swift`: associação nota ↔ `tool_use` (só blocos `text`)

## Especificação (por `tool_use`)
1. Se já houve falha no lote → `Not executed: an earlier computer action in this turn failed.` (texto exato).
2. Checar cancelamento/pausa.
3. Decodificar (`ToolsetDecoder`); erro → `is_error`.
4. Não mutante → executar direto (captura e zoom respeitam o app bloqueado).
5. Mutante: **snapshot S0** (`ContextProviding.snapshot(target:includeHashes:)`) → `PolicyEngine.evaluate`.
   - `deny` → erro com o motivo.
   - `confirm`: se já houve ação mutante executada neste lote → **regra de observação fresca** (erro específico, sem apresentar); senão: `interventions.beginCard` → `ownUI.placePanel(avoiding:)` → composer → `user.confirm` → `interventions.verifiedDecision`. Negação, timeout, gesto não comprovado ou monitor indisponível → erro "Negado pelo usuário." (ou o motivo). Allow → `ApprovalToken`.
   - Restaurar a UI esperada (`dismissCard`, esperar até 300 ms por app à frente, foco e ausência de janela própria sobre o alvo; `relinquishActivation` se o AeroPilot estiver ativo), aguardar 100 ms, **S1**, `ApprovalValidator.validate`. Inválido → erro "Aprovação invalidada antes da execução: <motivo>…".
   - `interventions.endCard`.
   - `allow` (só `.riskyOnly`) → S0 + S1 rápidos (passos 1, 5 e 6 da spec 07) e executar.
6. Executar **a própria instância `token.action`**, depois de conferir `CanonicalAction.encode(token.action).matches(token.canonicalAction)` imediatamente antes (falha → `actionMismatch`). Consumir o token, chamar `wipe()` e descartá-lo também em invalidação, negação ou cancelamento. Registrar no log só `cardID` e `match`.
7. Fim do lote: se houve ação mutante e o último resultado não é screenshot → aguardar `settleDelay` e anexar captura ao último resultado; após qualquer invalidação ou observação fresca, anexar captura sempre.
- `toolset_name: "computer"` em todo resultado de membro do toolset; nunca nos próprios.
- `ask_user` → `UserInteracting.ask`; `open_application` → política + cartão + `AppLaunching`.

## Critérios de aceite
- [ ] Um lote com N ações mutantes gera N cartões separados (modo `.all`), cada um no momento da sua vez; nunca um cartão para várias ações.
- [ ] Nenhum `perform` acontece sem token válido e consumido, quando a política exige confirmação.
- [ ] A ação executada é a instância do token, com codificação canônica idêntica (cenário S3o).
- [ ] A codificação canônica nunca chega a `SessionRecording`, `AgentEvent`, `tool_result` ou mensagens de erro.
- [ ] Todos os cenários de dispatcher da spec 09 passam.

## Testes
- `ToolDispatcherTests` (lista da spec 09) e `AgentNoteTests`, com `FakeContext`, `ScriptedUser`, `FakeInterventionMonitor`, `FakeOwnUI`, `RecordingActuator`, `FakeScreen` e `TestClock`.

## Complemento: entrada neutra ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- O dispatcher recebe `TurnItem`/`ProposedAction` (neutros) e devolve `ToolOutcome` neutros; o adaptador (T05) traduz para `tool_result`. Nenhuma lógica de segurança depende do provedor.
- `TurnItem.unsupported` → resultado de erro "Ação não suportada: <descrição>" e as ações seguintes do turno recebem o erro de não execução; nada é apresentado em cartão nem executado.

- [ ] `ToolDispatcherTests` cobre `.unsupported` no início, no meio e no fim do turno.

## Fora do escopo
O loop de requisições (T13) e as implementações reais dos ports (T08, T09, T14, T16).
