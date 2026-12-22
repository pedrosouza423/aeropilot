# T05 — Cliente HTTP Anthropic

**Depende de:** T04 · **RFs:** — · **Specs:** [03-agent-loop.md](../specs/03-agent-loop.md#erros-e-retries-anthropichttpclient), [00-overview.md](../specs/00-overview.md#decisões-em-aberto) (D7) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Implementar o `AnthropicHTTPClient` e o adaptador `AnthropicLLMProvider: LLMProviding`.

## Arquivos
- `Sources/AnthropicClient/AnthropicHTTPClient.swift`: `URLSession` injetável; headers `x-api-key`, `anthropic-version` (constante única), `content-type` e `anthropic-beta` só com betas ligados; timeout de 120 s; retries e erros tipados (`AnthropicError`: `.auth`, `.invalidRequest(message)`, `.rateLimited`, `.overloaded`, `.server`, `.payloadTooLarge`, `.network`, `.decoding`).
- `Sources/AnthropicClient/AnthropicLLMProvider.swift`: converte `AgentRequest` ↔ wire, lê a key de um provedor injetado (`APIKeyProviding`).
- `Tests/AnthropicClientTests/LiveSmokeTests.swift`: só roda com `AEROPILOT_LIVE_TEST=1` e `ANTHROPIC_API_KEY`.

## Especificação
- Política de retry da spec 03; `CancellationError` propagado sem retry.
- **D7:** na doc viva, verifique se `fallbacks: "default"` (beta `server-side-fallback-2026-07-01`) mantém o computer toolset aceito no modelo de fallback. Registre o resultado em `00-overview.md` (D7) e no CHANGELOG. Se houver dúvida, deixe **desligado**.
- Nunca logar a key, os headers ou o corpo com imagens.

## Critérios de aceite
- [ ] Testes de stub cobrem todos os ramos da tabela de erros.
- [ ] A chamada live (opcional) aceita uma requisição mínima com o toolset e uma imagem de 64×64.
- [ ] D7 registrado.

## Testes
- `HTTPClientTests` com `URLProtocol` stub: 200; 429 com `retry-after: 1` → 2ª tentativa OK; 529 → retry → 200; 400 sem retry; 401 sem retry; timeout; cancelamento; headers exatos; `anthropic-beta` ausente quando não há betas.

## Complemento: adaptador neutro, catálogo e teste de modelo ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
Especificação: [spec 11](../specs/11-providers-models-cost.md) §5; spec 04, seção [Provedores, modelos, uso e custo](../specs/04-interfaces.md#provedores-modelos-uso-e-custo-agentcore).
- `AnthropicLLMProvider` traduz a resposta em `TurnItem`/`ProposedAction`/`UsageRecord` (thinking só em `OpaqueTurn`; membro desconhecido → `.unsupported`).
- `AnthropicModelCatalog: ModelCatalog`: `listModels()` via `GET /v1/models`; `probe(model:)` com requisição mínima (toolset, `tool_choice` auto com `disable_parallel_tool_use`, imagem 64×64, `max_tokens` baixo); `estimatedProbeCost` a partir da `PriceTable` (≈ 4,6k tokens de entrada).
- Nenhum probe automático: só por chamada explícita da UI (T18).

- [ ] `ProviderAdapterTests` e `ModelCatalogTests` (spec 09) passam com stub.
- [ ] O live smoke test (opcional) registra o `usage` da requisição mínima para calibrar a estimativa do probe; anote o valor no CHANGELOG, sem a key.

## Fora do escopo
Streaming (Fase 2).
