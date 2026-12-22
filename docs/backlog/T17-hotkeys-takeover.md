# T17 — Hotkeys, kill switch e takeover

**Depende de:** T09, T14, T15 · **RFs:** RF08, RF09 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md#interrupção), [03-agent-loop.md](../specs/03-agent-loop.md#pausa-e-retomada)

## Objetivo
Atalhos globais (invocar, parar e `Esc` durante a execução), parada imediata e pausa por intervenção física.

## Arquivos
- `Sources/MacPlatform/HotkeyService.swift`: Carbon `RegisterEventHotKey` com pressionar e soltar (este último para o push-to-talk em T20); registro dinâmico de `Esc` só em `running`/`awaiting*`; os atalhos vêm dos Settings.
- `Sources/AeroPilotApp/InterruptionCoordinator.swift`: liga hotkeys e `InterventionMonitor` ao `AgentLoop` (`stop()`, `pauseForTakeover()`); os botões Retomar e Parar do painel.

## Especificação
- Parar: `cancelAll()` no atuador **antes** de cancelar a Task; meta < 200 ms.
- Takeover em `running`: evento físico global (clique, tecla, scroll) → pausa; eventos locais na UI do AeroPilot não pausam (exceto Parar).
- Durante um cartão, as regras C1–C9 (T11/T14) prevalecem.

## Critérios de aceite
- [ ] E2E 5 (parada < 200 ms, sem teclas presas) e E2E 6 (pausa e retomada).
- [ ] O `Esc` global só fica registrado enquanto o agente executa.

## Testes
- `InterruptionCoordinatorTests` com fakes: parar chama `cancelAll` antes de `stop`; takeover só em `running`; `Esc` registrado e desregistrado nas transições.

## Fora do escopo
Voz (T20).
