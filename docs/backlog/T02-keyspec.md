# T02 — Parser KeySpec e tabela de teclas

**Depende de:** T01 · **RFs:** RF04 · **Specs:** [05-perception-actuation.md](../specs/05-perception-actuation.md#tabela-keyspec)

## Objetivo
Converter strings no estilo xdotool (`"ctrl+s"`, `"super+shift+T"`, `"Return"`) em `KeyChord` com keycodes do macOS e modificadores, e normalizá-las para comparação na política.

## Arquivos
- `Sources/AgentCore/KeySpec.swift`: `KeySpec.parse(_:) throws(KeySpecError) -> KeyChord`; `KeyChord.normalized: String`; `KeyChord.displaySymbols: String` (ex.: "⌘⇧T"), usado pelo cartão; tabela de keycodes (`UInt16`) e de modificadores.
- `Sources/AgentCore/ToolsetDecoder.swift`: conversão `(name, input: JSONValue)` → `InputAction` para os 17 membros, usando o `KeySpec` em `key`/`hold_key` e nos modificadores de clique e scroll.

## Especificação
- Tabelas exatamente como na spec 05, incluindo a decisão `Delete` → 0x33.
- Os limites (`repeat` 1–100, `duration` ≤ 300, `scroll_amount` ≥ 1, coordenadas inteiras ≥ 0) são validados no decoder; violações → `ToolInputError` com mensagem pt-BR.
- `displaySymbols` usa a ordem do macOS: ⌃⌥⇧⌘ + tecla (↩ para Return, ⎋ para Escape, ⌫ para Delete).

## Critérios de aceite
- [ ] Todos os tokens da tabela mapeiam para o keycode esperado.
- [ ] Normalização e símbolos conforme a spec.
- [ ] O decoder cobre os 17 membros e rejeita entradas inválidas com mensagem clara.

## Testes
- `KeySpecTests`: tabela completa (parametrizada), sinônimos, case-insensitive, acordes só de modificadores, tokens desconhecidos, normalização (`"cmd+Q"` → `"super+q"`; `"shift+ctrl+t"` → `"ctrl+shift+t"`), `displaySymbols`.
- `ToolsetDecoderTests`: casos da spec 09.

## Fora do escopo
Postar eventos (T09); mapeamento por layout ativo (Fase 2).
