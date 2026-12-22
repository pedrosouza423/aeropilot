# T19 — Overlay de controle, log de sessão e métricas

**Depende de:** T08, T13, T15 · **RFs:** RF10, RF13 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md#indicador-de-controle), [04-interfaces.md](../specs/04-interfaces.md#formato-do-log-jsonl), [08-nfr.md](../specs/08-nfr.md), [ADR-0004](../adr/0004-privacidade-sem-persistir-capturas.md) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Indicador visível de controle (fora das capturas) e log JSONL local com redação e métricas.

## Arquivos
- `Sources/AeroPilotApp/Overlay/ControlOverlay.swift`: uma janela por tela, click-through, com estilos por estado (acesa, pulsando, tracejada, neutra em dry-run).
- `Sources/MacPlatform/SessionLogStore.swift`: implementa `SessionRecording`; um arquivo por sessão; eventos `task_started`, `api_call`, `capture`, `confirmation`, `revalidation`, `intervention`, `action`, `settings_changed` e `task_finished`; retenção de 7 dias ao iniciar; "Apagar histórico".
- `Sources/MacPlatform/LogRedactor.swift`: regras de redação.

## Critérios de aceite
- [ ] O overlay é visível durante a execução e ausente nas capturas (E2E 19).
- [ ] O log contém as métricas da spec 08 e nenhuma imagem, base64, key, header ou codificação canônica de ação (só `cardID` + `match`).
- [ ] "Apagar histórico" remove logs e capturas de debug.

## Testes
- `LogRedactionTests` (truncamento de `type` só no log; omissão em alto risco ou campo seguro; ausência de segredos e da codificação canônica, conforme a spec 09), `SessionLogStoreTests` (diretório temporário: retenção e apagar).

## Complemento: custo no log ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- Eventos `api_call` e `task_finished` com tokens por categoria, `estimatedCostUSD` e `priceTableDate`; evento `model_probe` (spec 04, Formato do log).
- `scripts/verify-log.py` soma os `api_call` e confere com `task_finished` (tolerância de arredondamento).

- [ ] `LogRedactionTests` continua garantindo ausência de key, imagens e codificação canônica nos eventos novos.

## Fora do escopo
UI de histórico (Fase 2).
