# T22 — Spike: OpenAI Responses API com a ferramenta `computer` (condicional, pós-MVP)

**Depende de:** T21 · **RFs:** — · **Specs:** [11-providers-models-cost.md](../specs/11-providers-models-cost.md#22-openai-responses-api-ferramenta-computer) §2.2 e §7, [07-safety-privacy.md](../specs/07-safety-privacy.md) · **Decisão:** D9

> **Condicional.** Só comece com autorização explícita do usuário. O spike faz chamadas pagas à API da OpenAI: exige conta e chave da OpenAI (guardada no Keychain, conta `openai-api-key`) e um orçamento definido pelo usuário antes. Não instale SDKs: use HTTP cru (`URLSession`) como no adaptador Anthropic.

## Objetivo
Responder com evidências se um adaptador OpenAI consegue cumprir **todas** as garantias da spec 07 e a §7 da spec 11, e a que custo e latência, **sem** mudar o comportamento do app.

## Antes de codificar
Releia a doc viva: https://developers.openai.com/api/docs/guides/tools-computer-use.md (modelos compatíveis, formato de `computer_call`/`computer_call_output`, safety checks, retenção com `store: false`, preços). Registre URL, data e divergências da spec 11 §2.2 no CHANGELOG.

## Arquivos
- `docs/spikes/T22-openai-computer.md`: relatório (o único entregável obrigatório).
- Opcional, atrás de `AEROPILOT_LIVE_TEST=1`: `Tests/SpikeOpenAITests/` com chamadas mínimas. Nenhum código no app.

## Especificação (perguntas a responder)
1. **Mapeamento:** cada ação de `computer_call.actions` mapeia para `InputAction` sem ambiguidade? Liste o que não mapeia (vira `.unsupported`).
2. **Uma ação por vez:** dá para garantir revisão e revalidação por ação? Medir com que frequência o modelo devolve listas com mais de uma ação mutante e se ele aceita bem o descarte das restantes (regra de observação fresca).
3. **Resultados de erro e negação:** como informar "Negado pelo usuário" e "Aprovação invalidada" quando `computer_call_output` só aceita captura? Testar texto adicional no input seguinte.
4. **Safety checks** do provedor: mapear para o cartão de confirmação (spec 07) sem auto-aprovar.
5. **Desktop macOS:** o modelo funciona com capturas reais de macOS (a doc só mostra sandboxes)? Usar 5 capturas estáticas e cenários 1–4 em dry-run (`DryRunActuator`), **sem** postar eventos reais.
6. **Uso e custo:** campos de `usage` disponíveis; preços atuais; custo estimado por passo comparado ao Sonnet 5.5 nas mesmas capturas, rotulado como estimativa, sem conclusão de economia com amostra pequena.
7. **Privacidade:** retenção de dados e o que `store: false` cobre ou não.

## Critérios de aceite
- [ ] Relatório responde às 7 perguntas com evidência (links, logs sem segredos) e separa hipóteses.
- [ ] Recomendação explícita: **seguir para T23** ou **arquivar**, com os motivos.
- [ ] D9 atualizada em `00-overview.md` + CHANGELOG.
- [ ] Nenhuma alteração no comportamento do app; `swift test` padrão (sem live) continua verde.

## Testes
Live opcionais, desabilitados por padrão. Nenhum teste automatizado posta eventos ou captura a tela.

## Fora do escopo
Implementar o adaptador (T23). Integrar o Codex (não documentado para terceiros; spec 11 §2.3).
