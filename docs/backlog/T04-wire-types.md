# T04 — Wire types da Messages API + fixtures golden

**Depende de:** T01 · **RFs:** RF04, RF05 · **Specs:** [03-agent-loop.md](../specs/03-agent-loop.md#protocolo-com-a-api-da-anthropic), [04-interfaces.md](../specs/04-interfaces.md#wire-types-anthropicclient), [ADR-0002](../adr/0002-claude-computer-toolset-http.md) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Modelar requisições e respostas da Messages API com fidelidade, incluindo o computer toolset, e o adaptador para os tipos do core.

## Antes de codificar
Confira na doc viva o formato do toolset, de `tool_result` com `toolset_name`, de `disable_parallel_tool_use` e de `stop_details`: https://platform.claude.com/docs/en/agents-and-tools/tool-use/computer-use-tool.md. Registre divergências no CHANGELOG.

## Arquivos
- `Sources/AnthropicClient/Wire/*.swift`: `MessagesRequest`, `ToolDefinition`, `ToolChoice` (`auto` + `disable_parallel_tool_use`), `ThinkingConfig` (só `adaptive`, sem `display`), `OutputConfig`, `ContentBlock` (incluindo `unknown(JSONValue)`), `MessagesResponse`, `Usage`, `StopDetails`, `APIErrorBody`.
- `Sources/AnthropicClient/RequestBuilder.swift`: monta o `MessagesRequest` a partir de `AgentRequest` + `AgentConfig` + `confirmationMode` (`.all` → `disable_parallel_tool_use: true`), com `cache_control` no system e no toolset.
- `Sources/AnthropicClient/ToolSchemas.swift`: `ask_user` e `open_application` exatamente como na spec 04.
- `Tests/Fixtures/*.json`: as fixtures listadas na spec 09, com a URL e a data de referência num campo `_comment` removido antes da comparação.

## Especificação
- Codificação com `.sortedKeys`; o toolset sem `name`/dimensões; nunca `temperature`/`top_p`/`top_k`, `tool_choice` `any`/`tool` nem prefill.
- Blocos `thinking`/`redacted_thinking`/`unknown` preservados **byte-equivalentes** (decodificar como `JSONValue` bruto e reemitir).
- `tool_result` com `toolset_name: "computer"` apenas para membros do toolset.

## Critérios de aceite
- [ ] JSON gerado igual às fixtures golden (modo `.all` e `.riskyOnly`).
- [ ] Decodificação tolerante a campos e blocos desconhecidos.
- [ ] Teste que falha se algum campo proibido aparecer no JSON.

## Testes
- `WireGoldenTests`, `WireDecodingTests`, `ForbiddenFieldsTests`, `ThinkingPreservationTests` (ida e volta byte-equivalente).

## Complemento: tradução neutra ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- Wire de `usage` completo: `input_tokens`, `output_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens` (campos ausentes → 0) e `model` da resposta.
- Wire de `GET /v1/models` (`id`, `display_name`, capacidades quando presentes; decodificação tolerante).
- Fixture `response_usage_cache.json` e `models_list.json` (com URL e data de referência).

- [ ] `usage` com e sem campos de cache decodifica.
- [ ] Lista de modelos decodifica mesmo com campos desconhecidos.

## Fora do escopo
Rede (T05).
