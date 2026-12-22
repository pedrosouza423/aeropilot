# 10 — Roadmap

## Fase 0: Especificação (concluída nesta etapa)
Specs `00`–`11`, ADRs 0001–0006 e backlog T00–T21 (MVP) + T22–T25 (condicionais, pós-MVP).

## Marco F0: fatia fina executável (antes do T01)
Protótipo conversacional para uso pessoal neste Mac: push-to-talk, balões na tela, ciclo Sonnet → ação confirmada → nova captura, dry-run inicial. Segurança reduzida e documentada como temporária. Ver [F0](../backlog/F0-fatia-fina.md).

## Fase 1: MVP (backlog T00–T21)
Objetivo: um app de barra de menus que executa tarefas curtas com segurança no display principal.
Inclui RF01–RF16: texto e voz push-to-talk, captura, 17 ações do toolset, `ask_user`, `open_application`, confirmação por ação com revalidação (padrão: toda ação mutante), classificador de intervenções, limitações documentadas, kill switch, takeover, overlay, onboarding, limites, log, dry-run e ajustes. Também: provedor Anthropic atrás da camada `ProviderAdapter`, modelo padrão `claude-sonnet-5-5` com seleção e teste de compatibilidade, e acompanhamento de uso e custo estimado com teto por tarefa (RF17–RF18; [spec 11](11-providers-models-cost.md)).
**Saída:** roteiro E2E com 100% dos cenários de segurança (5–9, 11–19) conforme esperado, ≥ 3/4 cenários de tarefa (1–4) com sucesso, cenários 20–22 (modelo e custo) conforme esperado e D1 decidida com números medidos de sucesso, tokens e custo estimado.

## Fase 2: Robustez e percepção melhor
| Item | Valor | Notas |
|---|---|---|
| Ferramenta `read_ui` (árvore AX da janela da frente como texto) | Cliques semânticos, menos capturas, leitura exata de texto | Limitar a profundidade e o tamanho; passa pela política (apps bloqueados) |
| Vários monitores | Usuários com monitor externo | Captura do display com a janela em foco ou imagem composta; geometria por display |
| Resposta falada (TTS) melhorada | Uso sem olhar a tela | Já existe opcional desde a F0; aqui: escolha de voz, velocidade e interrupção por fala |
| Escuta contínua (sem segurar atalho) | Conversa mais natural | Detecção de fala com indicador permanente; riscos de disparo acidental e de privacidade avaliados antes |
| Streaming SSE | Narração em tempo real e menor latência percebida | `eager_input_streaming` não se aplica ao toolset; streaming só dos blocos `text` (thinking nunca é exibido) |
| Tarefas longas | Mais de 50 passos | Preserved thinking impede podar o histórico livremente: usar compactação (beta) ou `prefix_mismatch_behavior: "drop_block"`; ver a doc de computer use, seção Context management |
| UI de histórico de sessões | Revisar o que o agente fez | Lê os JSONL |
| Edição das listas de apps e dos atalhos perigosos na UI | Personalização | Hoje via JSON em Settings |
| Redução de fadiga de confirmação, medida | Menos cliques sem perder segurança | Usar as métricas de taxa de aprovação/invalidação do log; avaliar "permitir esta classe de ação neste app nesta tarefa" com escopo curto, revalidação mantida e nunca para R1–R5 ou ações com efeito não verificável em navegador |
| Previsão de efeito melhor | Reduzir os "efeitos não verificáveis" | `read_ui` (AX) para papel e rótulo do alvo; contexto da página via `browser_toolset_20260801` (URL, elemento, tipo de formulário); detectar botões de submit e compra. Continua sendo heurística: o cartão mantém a incerteza explícita |
| Detecção de campo sensível além do AX | Cobrir Electron e web | Heurísticas por rótulo ("senha", "password", "CVV"), atributos do DOM via browser toolset; nunca tratar a ausência de detecção como prova |
| Revalidação mais robusta | Menos falsos positivos e negativos | Máscara de regiões animadas, comparação estrutural da árvore AX, calibração dos limiares com dados do E2E |
| Evidência de execução | Saber onde o evento chegou | Comparar AX e captura após a ação; marcar "efeito observado" no log |
| Harness de avaliação automatizado | Medir regressões de prompt e modelo | Cenários roteirizados em VM (ex.: Tart/UTM) com verificação automática do estado final |
| Mapeamento de teclas pelo layout ativo | Layouts não ANSI (ABNT2) | `UCKeyTranslate` |
| **Spike OpenAI Responses `computer` (T22)** | Avaliar um segundo provedor com dados | Condicional; sem promessa de adoção. Critérios na tarefa |
| **Adaptador OpenAI (T23)** | Escolha de provedor pelo usuário | Só se o T22 aprovar; mantém todas as garantias da spec 07 |
| **Benchmark de modelo local neste Mac (T24)** | Saber, com números, se local serve para algo aqui | Opcional; instalação só com aprovação explícita do usuário; resultado esperado (hipótese): inviável como agente, talvez útil como localizador de elementos |
| **Adaptador local experimental (T25)** | Privacidade: capturas não saem do Mac | Só se o T24 justificar; nunca padrão; rotulado "experimental" |
| Uso via Admin/Usage API | Conferir gasto real da organização | Exige chave de admin; opcional |
| Controles de custo adicionais | Ex.: `zoom` desligável (≈ 410 tokens a menos por requisição), imagem menor, poda/compactação de histórico | Medir antes; nenhuma promessa de economia; podem reduzir a precisão |

### Limitações que permanecem conhecidas após a Fase 2
As limitações listadas em [07-safety-privacy.md](07-safety-privacy.md#limitações-conhecidas) diminuem, mas não desaparecem: efeitos de cliques continuam não totalmente previsíveis, listas e detecções seguem heurísticas e sempre há uma janela de corrida residual. A revisão humana por ação continua disponível e é o padrão.

## Fase 3: Produto
| Item | Notas |
|---|---|
| Ferramentas determinísticas (AppleScript, Atalhos, App Intents) | Com política própria e confirmação; muito mais confiáveis que cliques para tarefas conhecidas |
| Receitas reutilizáveis ("faça o de sempre") | Prompt + passos salvos, sempre revisáveis |
| Execução em segundo plano ou em display virtual | Agente não disputa o mouse com o usuário |
| Notarização, distribuição e atualização automática | Developer ID; Sparkle ou equivalente (exige ADR para dependência) |
| Modelo local para percepção ou triagem | Pode reduzir o envio de imagens. **Neste Mac Intel** a avaliação ([spec 11 §2.4](11-providers-models-cost.md#24-modelo-local-neste-mac)) indica latência alta (hipótese sem benchmark); depende do T24 ou de hardware Apple Silicon |
| Integração com o navegador via `browser_toolset_20260801` | Tarefas web mais robustas que pixels |
