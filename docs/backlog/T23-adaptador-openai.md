# T23 — Adaptador OpenAI (condicional ao T22)

**Depende de:** T22 aprovado pelo usuário · **RFs:** RF17, RF18 · **Specs:** [11-providers-models-cost.md](../specs/11-providers-models-cost.md) §7, [04-interfaces.md](../specs/04-interfaces.md#provedores-modelos-uso-e-custo-agentcore), [07-safety-privacy.md](../specs/07-safety-privacy.md)

> Só existe se o relatório do T22 recomendar seguir e o usuário aprovar. Se exigir pacote externo, escreva antes um ADR (regra do CLAUDE.md).

## Objetivo
Adicionar `OpenAIClient` (novo target) com `OpenAILLMProvider: LLMProviding` e `OpenAIModelCatalog: ModelCatalog`, selecionável nos Ajustes, mantendo **todas** as garantias da spec 07.

## Arquivos
- `Sources/OpenAIClient/` (wire types, cliente HTTP, adaptador, catálogo); `Tests/OpenAIClientTests/` com fixtures golden.
- Keychain: conta `openai-api-key`. Settings: `provider = openAI`; preços na `PriceTable` com fonte e data.

## Especificação
- Traduz `computer_call` em `TurnItem`s; após a **primeira ação mutante executada**, descarta as restantes do mesmo `computer_call` e devolve captura nova (regra de observação fresca), conforme o desenho validado no T22.
- Safety checks do provedor → cartão de confirmação adicional; nunca reconhecidos automaticamente.
- `usage` → `UsageRecord`; sem preço → `.unknown`.
- Onboarding e Ajustes: aviso de que as capturas vão para a OpenAI quando esse provedor estiver ativo.

## Critérios de aceite
- [ ] Toda a suíte do core passa com `FakeLLM` simulando respostas no estilo OpenAI (mesmos cenários S1–S17).
- [ ] Cenários E2E 1–4, 7, 13–17 e 20–22 repetidos com o provedor OpenAI e registrados em 09 §Resultados.
- [ ] Nenhuma regressão no provedor Anthropic.

## Testes
Golden de request/response, stub HTTP, `ProviderAdapterTests` equivalentes; live só com `AEROPILOT_LIVE_TEST=1`.

## Fora do escopo
Codex app; outros provedores.
