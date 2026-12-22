# ADR-0002 — Claude Messages API com `computer_toolset_20260801` via HTTP

- **Status:** aceito (complementado pelo [ADR-0006](0006-provedores-modelos-e-custo.md): camada de provedores e modelo padrão Sonnet 5.5)
- **Data:** 2026-12-22
- **Relacionados:** [03-agent-loop.md](../specs/03-agent-loop.md), [04-interfaces.md](../specs/04-interfaces.md), T04, T05, T12

## Contexto
O agente precisa de um modelo que entenda capturas de tela e proponha ações de mouse e teclado. A Anthropic oferece computer use como ferramenta cliente: a aplicação executa as ações e devolve resultados e capturas. Os modelos atuais (`claude-opus-5-5`, `claude-sonnet-5-5`) aceitam computer use na API da Anthropic **só** pelo toolset `computer_toolset_20260801` (GA, sem header beta). Não há SDK oficial da Anthropic para Swift.

## Decisão
- Usar a **Messages API** (`POST /v1/messages`) com `{"type": "computer_toolset_20260801"}` (sem `name` e sem dimensões de tela) e duas ferramentas próprias com `strict: true`: `ask_user` e `open_application`.
- Cliente **HTTP próprio** com `URLSession` no target `AnthropicClient`, isolado do core por `LLMProviding`.
- Modelo padrão `claude-opus-5-5` (**substituído por `claude-sonnet-5-5` em 2026-12-22; ver [ADR-0006](0006-provedores-modelos-e-custo.md)**), `effort` explícito (`medium`), configuráveis (D1). `thinking: {"type":"adaptive"}` sem `display`; blocos de thinking são preservados intactos no histórico e **nunca exibidos**.
- `tool_choice: {"type":"auto", "disable_parallel_tool_use": true}` no modo padrão de confirmação (uma ação por turno; ver ADR-0003).
- Loop próprio (não Managed Agents), porque as ações rodam no Mac do usuário e cada ação precisa de aprovação humana antes da execução.
- Histórico **append-only** (preserved thinking); sem poda no MVP (tarefas ≤ 50 passos).
- Capturas redimensionadas localmente dentro dos limites (a API rejeita, e não redimensiona, imagens grandes demais no toolset).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| `computer_20251124` (beta) | Retorna 400 para Opus 5.5 e Sonnet 5.5 na API da Anthropic |
| Managed Agents | O toolset de computer use não está disponível lá, e o ambiente é o Mac local |
| SDK de outra linguagem via ponte | Mais complexidade que um cliente HTTP pequeno e testável |
| Modelos de outros provedores | Fora do escopo; o protocolo do toolset é específico |

## Consequências
- (+) Formato de ações bem definido (17 membros) e semântica clara de lotes e erros.
- (+) Cliente pequeno, testável com stubs e fixtures golden.
- (−) O cliente precisa acompanhar mudanças da API; o executor deve conferir a doc viva antes de T04/T05.
- (−) Uma ação por turno aumenta latência e custo por tarefa; é o preço aceito pela revisão por ação.
- (−) Capturas saem do Mac para a API (coberto por consentimento e pela política de privacidade, ADR-0004).
