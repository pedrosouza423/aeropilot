# ADR-0006 — Camada de provedores, Sonnet como padrão, OpenAI e local condicionais, custo estimado

- **Status:** aceito
- **Data:** 2026-12-22
- **Complementa:** [ADR-0002](0002-claude-computer-toolset-http.md)
- **Relacionados:** [11-providers-models-cost.md](../specs/11-providers-models-cost.md), T01, T04, T05, T06, T12, T13, T15, T18, T19, T21–T25

## Contexto
O usuário quer usar o app **neste Mac** (MacBook Pro 2019, i9-9980HK, 64 GB, Radeon Pro 5300M de 4 GB, macOS 26 Intel) com um **Sonnet compatível** ou uma alternativa como o **Codex**. Também quer escolher o modelo, acompanhar uso e custo, e saber se um **modelo local** é viável. A avaliação completa, com evidências e hipóteses separadas, está na spec 11.

## Decisão
1. **Provedor do MVP: Anthropic**, modelo padrão **`claude-sonnet-5-5`**, com seleção entre os modelos que passarem no teste de compatibilidade (Opus 5.5, Haiku 5.5 e versões mais novas).
2. **Camada `ProviderAdapter`** desde o MVP: o core trabalha com tipos neutros (`ProposedAction`, `TurnItem`, `UsageRecord`), e cada provedor traduz o próprio protocolo. O MVP implementa só o adaptador Anthropic.
3. **OpenAI Responses API (`computer`)**: não entra no MVP. Spike de compatibilidade **depois do MVP** (T22) e adaptador só se o spike aprovar (T23).
4. **Codex**: não integrar, porque a documentação não mostra Computer Use acessível a apps de terceiros. Fica como alternativa de produto, de uso independente.
5. **Modelo local**: não entra no MVP nem é padrão. Benchmark opcional (T24), com instalação aprovada pelo usuário; adaptador experimental condicionado aos números (T25).
6. **Uso e custo**: contagem pelo campo `usage` de cada resposta; custo **estimado** a partir de uma tabela de preços local, datada e editável; teto opcional por tarefa. Sem promessa de economia.

## Alternativas consideradas
| Alternativa | Por que não agora |
|---|---|
| Opus 5.5 como padrão (decisão anterior) | O usuário pediu Sonnet; o Opus continua selecionável e entra na medição do D1 |
| OpenAI no MVP | O protocolo é diferente (lista de ações, checagens de segurança, retorno de captura) e não há controle documentado de uma ação por turno; o risco de atrasar o MVP é alto |
| Integrar o Codex | Não há API documentada de Computer Use para terceiros; o suporte a Intel não está documentado |
| Modelo local no MVP | Sem Metal confiável nesta GPU, 4 GB de VRAM e CPU AVX2: latência estimada de dezenas de segundos a minutos por passo, e qualidade inferior [H] |

## Consequências
- (+) Trocar ou adicionar um provedor não muda o loop, a política nem a confirmação.
- (+) O usuário vê tokens e uma estimativa de custo por tarefa, dia e mês.
- (−) Um pouco mais de abstração no T01, T04, T12 e T13.
- (−) A estimativa de custo pode divergir da cobrança; a fonte de verdade é o Console.
- (−) Este Mac está no fim do ciclo de suporte a Intel (Tahoe é a última versão); o projeto evita depender de recursos exclusivos de Apple Silicon.
