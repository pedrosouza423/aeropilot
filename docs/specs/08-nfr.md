# 08 — Requisitos não funcionais

| ID | Categoria | Requisito | Como medir |
|---|---|---|---|
| RNF01 | Latência | Captura + redimensionamento + codificação p95 < 250 ms (display principal, 1536×960 pt) | Evento `capture.latencyMs` no log, 20 amostras |
| RNF02 | Latência | Execução de ação atômica < 50 ms (exceto `type` longo, `wait`, `hold_key`, drag) | `action.latencyMs` |
| RNF03 | Latência | Overhead local por passo (tudo exceto a chamada à API e o settle) p95 < 400 ms | Diferença entre a duração do passo e `api_call.latencyMs` |
| RNF04 | Responsividade | Parada efetiva < 200 ms (último evento sintético após o acionamento) | Teste manual E2E 5 com timestamps no log |
| RNF05 | Responsividade | Painel abre em < 300 ms após o atalho | Manual |
| RNF05a | Responsividade | Cartão de confirmação aparece em < 400 ms após o `tool_use` (snapshot S0 + miniatura + composição) | Log `confirmation` (campo `presentMs`) |
| RNF05b | Responsividade | Revalidação S1 (restaurar UI + captura + hashes + AX + validação) p95 < 450 ms, dos quais o snapshot < 150 ms | Log `revalidation.latencyMs` |
| RNF05c | Segurança | 100% das ações mutantes no modo `.all` têm `confirmation(allow)` + `revalidation(valid)` imediatamente antes de `action` | Script de verificação do JSONL em T21 |
| RNF05d | Segurança | Classificador de intervenções: falha fechado (nenhum evento não classificado resulta em aprovação válida) | Testes C1–C9 |
| RNF05e | Usabilidade | Taxa de invalidação por falso positivo (sem mudança real) < 10% nos cenários E2E 1–4 | Log + observação manual |
| RNF06 | Recursos | RAM < 300 MB durante a tarefa; < 80 MB ocioso | Monitor de Atividade |
| RNF07 | Recursos | CPU ociosa ≈ 0% (sem timers ou polling fora de tarefas) | Monitor de Atividade |
| RNF08 | Confiabilidade | Todo `tool_use` recebe exatamente um `tool_result` antes da próxima requisição | Teste de integração com FakeLLM |
| RNF09 | Confiabilidade | Nenhuma tecla ou botão preso após parada, erro ou crash do lote | Testes com RecordingActuator + manual |
| RNF10 | Confiabilidade | Erros de rede e API não derrubam o app; mensagem acionável; a sessão pode continuar | Testes com stub HTTP |
| RNF11 | Custo | Tokens por tarefa (entrada, saída, cache) e custo **estimado** visíveis no painel e no resumo; totais de dia e mês em Ajustes; limite de saída configurável (padrão 200k) | UI + log |
| RNF11a | Custo | O custo estimado de cada `api_call` bate com o recálculo manual a partir de `usage` × `PriceTable` (diferença ≤ US$ 0,0001); modelo sem preço → "desconhecido", nunca 0 | Testes `UsageMeterTests` + conferência de 3 requisições contra o Console no T21 |
| RNF11b | Custo | Teto por tarefa (padrão US$ 2,00) impede nova requisição assim que a estimativa acumulada o atinge | Teste de loop S14 |
| RNF11c | Transparência | Nenhuma UI ou doc promete economia; a UI identifica valores como "estimativa" com a data da tabela de preços | Revisão de strings |
| RNF12 | Custo | Prompt caching efetivo: `cache_read_input_tokens > 0` a partir do 2º passo | Log `api_call.cacheReadTokens` |
| RNF13 | Observabilidade | Log por passo: latência da API, tokens in/out/cache, latência de captura e ação, decisão de política | Inspeção do JSONL |
| RNF14 | Privacidade | Nenhuma imagem ou segredo em disco por padrão | Checklist da spec 07 |
| RNF15 | Acessibilidade | Controles da UI com rótulos de VoiceOver; tudo operável por teclado | Manual com VoiceOver |
| RNF16 | Qualidade de código | Swift 6 strict concurrency, sem warnings no `AgentCore`/`AnthropicClient`; sem `try!`/force unwrap fora de testes | `swift build` |
| RNF17 | Testabilidade | `AgentCore` com cobertura de linhas ≥ 80% | `swift test --enable-code-coverage` + `llvm-cov report` |
| RNF18 | Portabilidade | macOS 14+; **alvo principal: este Mac Intel (x86_64, macOS 26 Tahoe)**; nada pode exigir Apple Silicon (MLX, Foundation Models etc.); Apple Silicon continua suportado | Build x86_64 nativo; build universal opcional em `bundle.sh` (`--arch arm64 --arch x86_64`) |
| RNF19 | Localização | Todas as strings de UI em `Localizable` (pt-BR) | Revisão |

Metas de **sucesso de tarefa** (não bloqueiam o MVP, servem para D1): ≥ 3 dos 4 cenários de tarefa (1–4) com sucesso no modelo e effort padrão. Os cenários de segurança (5–9, 11–19) são **obrigatórios**: 100% devem se comportar como esperado, e mediana ≤ 15 passos nos cenários 1–4.
