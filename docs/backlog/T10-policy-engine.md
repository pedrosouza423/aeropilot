# T10 — PolicyEngine

**Depende de:** T01, T02 · **RFs:** RF06 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md) (Classificação das ações, Modos de confirmação, PolicyEngine, Limitações conhecidas), [ADR-0003](../adr/0003-policy-engine-deterministico.md)

## Objetivo
Implementar a política determinística como **defesa em profundidade**: nega o que é sabidamente proibido e decide `confirm` ou `allow` conforme o modo (**padrão `.all`**, em que toda ação mutante → `confirm`).

## Arquivos
- `Sources/AgentCore/PolicyEngine.swift`: `evaluate(_:snapshot:)`, `isMutating(_:)`, regras R1–R9, casamento de `AppMatcher`, normalização de acordes, `KnownEffects` (tabela determinística de efeitos conhecidos com textos "normalmente…").

## Especificação
- Classificação mutante/não mutante da spec 07 (`scroll` é mutante; `mouse_move` não).
- `focusedElementIsSecure == nil` → **desconhecido**: não dispara R2, mas também nunca libera; o composer (T11) adiciona o aviso.
- A política não usa a nota do modelo para decidir.
- Comentário no topo do arquivo: "Defesa em profundidade; não é garantia. Ver spec 07 §Limitações."

## Critérios de aceite
- [ ] Com `PolicyConfig.default`, toda ação mutante dá `confirm` e toda não mutante dá `allow`.
- [ ] R1–R9 e a precedência conforme a spec.

## Testes
- `PolicyEngineTests` (casos da spec 09), incluindo os 17 membros + `open_application` × modos `.all`/`.riskyOnly` × apps (bloqueado, alto risco, navegador, comum, desconhecido).

## Fora do escopo
Obter o snapshot (T14) e apresentar o cartão (T16).
