# 01 — Produto e requisitos funcionais

## Proposta
Um assistente na barra de menus que recebe um pedido em linguagem natural ("abra o TextEdit e escreva um rascunho de e-mail para a equipe sobre a reunião de sexta") e o executa no Mac, vendo a tela e usando mouse e teclado. O usuário acompanha cada passo, pode parar a qualquer momento e, **por padrão, revisa e aprova cada ação que altera algo** (cliques, digitação, teclas, rolagem, abrir apps). Ações só de observação (capturas, zoom) não pedem aprovação.

## Persona do MVP
Usuário técnico (o dono do repositório) que quer automatizar **tarefas curtas** (1 a 5 minutos, até ~50 passos) em apps comuns: Finder, TextEdit, Notas, Calculadora, Safari/Chrome. Tem uma API key da Anthropic e aceita conceder permissões de Acessibilidade e Gravação de Tela.

## Jornadas

### J1 — Primeiro uso
1. Abre `AeroPilot.app`. Um ícone aparece na barra de menus e a janela de **Boas-vindas** abre.
2. Lê e aceita o **consentimento**: o que o app faz, que capturas de tela vão para a API da Anthropic, os riscos de controlar o Mac real, a recomendação de testar em usuário separado ou VM, que **por padrão cada ação será revisada** por ele e as **limitações**: o AeroPilot não consegue prever com certeza o efeito de um clique ou texto (principalmente em navegadores), e as listas de apps, a detecção de campos de senha e as intenções declaradas pelo agente não são garantias.
3. Cola a **API key** e clica em "Testar conexão". O app faz uma chamada mínima; o resultado é ✓ ou uma mensagem de erro.
4. Vê a lista de **permissões** com o status ao vivo (Acessibilidade e Gravação de Tela obrigatórias; Microfone e Fala opcionais) e botões "Abrir Ajustes" para cada uma.
5. Se a Gravação de Tela foi concedida agora, o app pede para **reiniciar** (botão "Reiniciar AeroPilot").
6. Estado final: "Pronto. Use ⌃⌥Space para chamar o AeroPilot." Até concluir o onboarding, o app fica em **dry-run forçado**.

### J2 — Tarefa por texto
1. `⌃⌥Space` (ou o menu → "Novo pedido") abre o **painel flutuante** com foco no campo de texto.
2. O usuário digita o pedido e pressiona Enter.
3. A borda da tela acende (indicador de controle) e o ícone da barra de menus muda para "executando".
4. O painel mostra uma **linha do tempo**: notas de progresso do modelo ("Vou abrir o TextEdit…") e cada ação em linguagem humana ("Clicar em (412, 230) no TextEdit", "Digitar 'Olá, equipe…'", "Pressionar ⌘N").
5. Ao terminar: a borda apaga, o painel mostra o **resumo final** do agente e um rodapé discreto com passos, duração e tokens.

### J3 — Tarefa por voz
1. Com o painel aberto ou não, o usuário **segura** `⌃⌥V` e fala.
2. O painel abre (se fechado) com a transcrição parcial aparecendo no campo e um indicador "Ouvindo…".
3. Ao soltar, a transcrição final fica no campo. Enter envia (padrão D3) ou envia automaticamente (opção).

### J4 — Confirmação de cada ação (padrão)
1. No modo padrão ("revisar toda ação"), **antes de cada ação mutante** o agente para e o painel mostra um **cartão de confirmação** para **essa única ação**. Nunca há cartão de lote.
   - Título: "Revisar ação"
   - **Ação:** exata e completa: "Clicar em (612, 402)", "Digitar:" com o **texto inteiro**, "Pressionar ⌘Q".
   - **Alvo:** "Safari — janela 'Pedido #123' — botão 'Finalizar compra'", ou "elemento não identificado"; **miniatura** da região com um marcador no ponto exato.
   - **Efeito pretendido:** efeito conhecido ("normalmente fecha o aplicativo Safari") e/ou "Segundo o agente (não verificado): vou clicar em 'Finalizar compra' para concluir o pedido". Se nada for conhecido: "**Efeito não verificável.** O AeroPilot não consegue prever o resultado desta ação."
   - **Avisos de incerteza**, quando aplicáveis: "Em páginas web, um clique pode enviar formulários, publicar ou comprar", "Enter pode enviar ou confirmar", "Este app não informa se o campo é de senha".
   - Botões: **Permitir** (`⌘↩`, ativo após 1 s) e **Negar** (`Esc`); contador "Negado automaticamente em 60 s".
2. O cartão não rouba o foco do app alvo nem cobre o alvo.
3. Permitir → o AeroPilot **revalida** o alvo e o estado e executa **somente a ação revisada**. Se algo mudou (tela, janela, elemento, foco, outra interação sua, tempo), a aprovação é **invalidada**: a ação não executa, o painel mostra "Aprovação cancelada: a tela mudou (motivo)" e o agente observa de novo e propõe outra vez, com um novo cartão.
4. Negar, timeout, mudar de tarefa ou ajustes, ou qualquer interação ambígua → a ação não executa, as ações seguintes do lote também não, e o modelo é informado.
5. Em Ajustes, o usuário pode optar pelo modo "revisar só ações de risco", depois de ler um aviso e marcar um checkbox. Nesse modo, ações classificadas como de risco continuam passando pelo cartão.

### J5 — Interrupção e takeover
- **Parar:** `⌃⌥⌘.`, `Esc` (enquanto executa) ou o botão Parar. O efeito é imediato: nenhum evento sintético novo, teclas e botões soltos, estado "Parado pelo usuário".
- **Takeover:** se o usuário clicar ou digitar fisicamente durante a execução, o agente **pausa** após a ação atômica em curso. O painel mostra "Pausado: você assumiu o controle" com os botões **Retomar** e **Parar**. Retomar tira uma captura nova e avisa o modelo de que a tela pode ter mudado.
- **Continuação:** depois de parar ou concluir, o usuário pode digitar uma nova instrução na mesma sessão ("na verdade, salve como rascunho.txt").

### J0 — Conversa com balões (fatia fina F0, base da experiência)
Você segura `⌃⌥V`, fala e solta; a transcrição aparece num balão e é enviada. O Sonnet responde em **balões na tela** (só texto destinado a você): mensagens somem sozinhas; perguntas e confirmações ficam até você responder. Antes de cada ação mutante, o balão **aponta para o alvo** com Permitir/Negar. Detalhes em [F0](../backlog/F0-fatia-fina.md#experiência-alvo).

### J6 — Pergunta do agente
O agente chama `ask_user` ("Encontrei duas planilhas chamadas Orçamento. Qual devo abrir?"). O painel mostra a pergunta e um campo de resposta. Sem resposta em 120 s, o modelo recebe "Sem resposta (timeout)." e deve encerrar ou seguir um caminho seguro.

## Requisitos funcionais
| ID | Requisito | Critério de aceite resumido |
|---|---|---|
| RF01 | Entrada por texto no painel flutuante, aberto por atalho global e pelo menu | `⌃⌥Space` abre o painel com foco no campo em < 300 ms; Enter envia |
| RF02 | Voz push-to-talk com reconhecimento on-device (pt-BR, en-US) | Transcrição aparece no campo; sem on-device → voz desabilitada com aviso |
| RF03 | Captura do display principal excluindo as janelas do AeroPilot, redimensionada dentro dos limites | Imagem dentro de `maxEdge`/`maxTokens`; o painel e o overlay não aparecem |
| RF04 | Execução dos 17 membros do toolset | Cada membro tem teste com fake e verificação manual |
| RF05 | Ferramentas próprias `ask_user` e `open_application` | Schemas `strict`; resultados corretos, inclusive timeout e negação |
| RF06 | Política determinística `allow`/`confirm`/`deny` antes de cada ação, como defesa em profundidade (não garantia); **padrão: confirmar toda ação mutante** | Cada regra da spec 07 tem teste; padrão de fábrica `.all` |
| RF07 | Confirmação **por ação** (nunca por lote) com ação, alvo, miniatura, efeito pretendido ou incerteza explícita; revalidação antes de executar; só a ação revisada executa; timeout nega; só o gesto de decisão comprovado é isento da detecção de intervenção | Timeouts de 60 s (confirmação) e 120 s (pergunta); testes de revalidação e classificação C1–C9 |
| RF08 | Kill switch: nenhum evento depois do cancelamento | Parada efetiva < 200 ms; nenhuma tecla presa |
| RF09 | Takeover: input físico pausa; retomar tira captura nova | Eventos sintéticos não disparam a pausa |
| RF10 | Indicador visível de controle (borda + ícone por estado), fora da captura | Visível durante a execução; ausente nas imagens enviadas |
| RF11 | Onboarding: consentimento, API key, permissões, teste de conexão | Primeiro uso do zero até "Pronto" |
| RF12 | Limites por tarefa: 50 passos, 10 min, tokens de saída (padrão 200k) | Ao atingir, encerra com resumo e motivo |
| RF13 | Log local JSONL sem imagens nem segredos; "Apagar histórico" | Retenção de 7 dias; apagar remove tudo |
| RF14 | Modo dry-run | Ações registradas na linha do tempo e no log, sem eventos reais |
| RF15 | Ajustes: modelo, effort, modo de confirmação (padrão: revisar toda ação; mudar exige aviso + checkbox), listas de apps, atalhos, idioma da voz, log, dry-run | Persistem entre execuções |
| RF16 | Limitações de segurança documentadas e visíveis (onboarding, README, aviso do modo) | Textos presentes; spec 07 §Limitações |
| RF17 | Escolha de provedor e modelo: MVP com Anthropic, padrão `claude-sonnet-5-5`; lista via Models API; botão "Testar modelo" (custo estimado antes; só por ação do usuário); só modelos compatíveis selecionáveis; trocar modelo inicia nova conversa | Cenário E2E 20; `ModelCatalogTests`; [spec 11 §5](11-providers-models-cost.md#5-escolha-de-modelo-requisitos) |
| RF18 | Uso e custo: tokens por categoria e custo **estimado** por tarefa (painel e resumo), por dia e por mês (Ajustes → Uso); tabela de preços datada e editável; teto opcional por tarefa (padrão US$ 2,00); nenhum texto promete economia | Cenários E2E 21–22; `UsageMeterTests`; S14–S15; [spec 11 §6](11-providers-models-cost.md#6-acompanhamento-de-uso-e-custo-requisitos) |

## Estados visuais
| Estado do agente | Ícone na barra de menus | Borda de tela | Painel |
|---|---|---|---|
| idle | contorno de avião, cinza | apagada | campo de texto |
| running (thinking/acting) | avião preenchido, animação suave | acesa (cor de destaque, 4 pt) | linha do tempo + botão Parar |
| awaitingConfirmation / awaitingUser | avião com ponto de exclamação | acesa, pulsando | cartão de confirmação ou pergunta |
| paused | avião com ícone de pausa | tracejada | Retomar / Parar |
| completed / failed / cancelled | volta ao idle após 3 s | apagada | resumo ou erro + campo para continuação |
| dry-run ativo | selo "DRY" no ícone | borda em cor neutra | faixa "Modo de teste: nenhuma ação real" |

A identidade visual (ícone de avião estilizado, cores) é original. Use SF Symbols (`airplane`, `airplane.circle`, `pause.circle`, `exclamationmark.circle`) no MVP.

## Textos de UI (pt-BR, chaves de `Localizable`)
| Chave | Texto |
|---|---|
| `panel.placeholder` | "O que você quer que eu faça?" |
| `panel.stop` | "Parar" |
| `status.thinking` | "Pensando…" |
| `status.paused.takeover` | "Pausado: você assumiu o controle" |
| `status.cancelled` | "Parado pelo usuário" |
| `status.limit.steps` | "Limite de passos atingido" |
| `status.limit.time` | "Limite de tempo atingido" |
| `confirm.title` | "Revisar ação" |
| `confirm.effect.unknown` | "Efeito não verificável. O AeroPilot não consegue prever o resultado desta ação." |
| `confirm.effect.agent` | "Segundo o agente (não verificado): %@" |
| `confirm.effect.undeclared` | "O agente não declarou o efeito pretendido." |
| `confirm.target.unknown` | "Elemento não identificado (o app não expõe acessibilidade nessa região)" |
| `confirm.warn.web` | "Em páginas web, um clique pode enviar formulários, publicar ou comprar." |
| `confirm.warn.enter` | "Enter pode enviar ou confirmar." |
| `confirm.warn.secureUnknown` | "Este app não informa se o campo é de senha." |
| `confirm.invalidated` | "Aprovação cancelada: a tela mudou (%@). O agente vai observar de novo." |
| `confirm.unverifiedGesture` | "Gesto de confirmação não verificado; ação negada." |
| `confirm.monitorUnavailable` | "Monitor de intervenções indisponível: não é possível aprovar ações." |
| `settings.mode.warning` | "No modo 'só ações de risco', cliques e textos que o AeroPilot não reconhece como arriscados serão executados sem a sua revisão. A classificação é aproximada: um clique comum num navegador pode enviar um formulário, publicar ou comprar." |
| `confirm.allow` | "Permitir" |
| `confirm.deny` | "Negar" |
| `confirm.autoDeny` | "Negado automaticamente em %d s" |
| `ask.timeout` | "Sem resposta (timeout)." |
| `error.network` | "Sem conexão com a API. Verifique a internet e tente de novo." |
| `error.auth` | "A API key foi recusada. Revise-a nos Ajustes." |
| `error.refusal` | "O modelo recusou esta tarefa." |
| `error.permission.screen` | "Falta a permissão de Gravação de Tela." |
| `error.permission.ax` | "Falta a permissão de Acessibilidade." |
| `dryrun.banner` | "Modo de teste: nenhuma ação real será executada" |
| `onboarding.ready` | "Pronto. Use ⌃⌥Space para chamar o AeroPilot." |
| `model.test` | "Testar modelo" |
| `model.test.cost` | "O teste faz uma chamada à API (custo estimado: %@). Continuar?" |
| `model.compatible` | "Compatível (testado em %@)" |
| `model.incompatible` | "Incompatível: %@" |
| `model.switch.newConversation` | "Trocar o modelo inicia uma nova conversa." |
| `usage.task` | "Esta tarefa: %@ tokens · ~%@ (estimativa)" |
| `usage.unknown` | "Custo desconhecido: este modelo não está na tabela de preços." |
| `usage.disclaimer` | "Valores estimados com preços de %@. O valor cobrado de fato aparece no Console da Anthropic." |
| `usage.pricesStale` | "A tabela de preços tem mais de 60 dias. Confira os preços atuais." |
| `status.limit.cost` | "Limite de gasto estimado atingido (%@)" |
| `usage.capInactive` | "Custo desconhecido: o teto de gasto está inativo nesta tarefa." |

## Fora do MVP
Vários monitores, tarefas com mais de 50 passos, agendamento, receitas, árvore de acessibilidade como percepção, execução em segundo plano, distribuição e notarização. **Provedor OpenAI e modelo local** (condicionais: T22–T25); **Codex** não é integrável (spec 11 §2.3). Ver [10-roadmap.md](10-roadmap.md).
