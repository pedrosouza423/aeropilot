# F0 — Fatia fina: protótipo conversacional executável

**Depende de:** — (primeiro marco; inclui o T00 inteiro) · **RFs (parciais):** RF01, RF02, RF03, RF04, RF05, RF07, RF08, RF12, RF14, RF18 · **Decisão:** D13 (usuário, 2026-12-22)

**Specs a ler:** [00-overview](../specs/00-overview.md), [03-agent-loop](../specs/03-agent-loop.md) (protocolo, nota de intenção, resultados, erros), [04-interfaces](../specs/04-interfaces.md) (tipos citados abaixo), [05-perception-actuation](../specs/05-perception-actuation.md) (captura, ImageSizing, CoordinateMapper, atuação, KeySpec), [06-voice](../specs/06-voice.md), [07-safety-privacy](../specs/07-safety-privacy.md) (comportamento do cartão; apps bloqueados), [11-providers-models-cost](../specs/11-providers-models-cost.md) §6.

## Por que existe
O usuário quer **ver o AeroPilot funcionando neste Mac** o quanto antes, como protótipo pessoal. A F0 entrega um ciclo completo e conversacional (fala → Sonnet → balão na tela → ação confirmada → nova captura) **antes** do backlog completo, com uma parte da segurança reduzida e documentada como limitação temporária. Depois da F0, o backlog T01–T21 continua e amplia o mesmo código; nada da F0 deve ser descartável.

## Experiência alvo
1. Você segura `⌃⌥V`, fala ("abre o TextEdit e escreve 'Olá do AeroPilot' num documento novo") e solta.
2. Um balão mostra a transcrição por um instante, e ela é enviada ao Sonnet (`claude-sonnet-5-5`).
3. O Sonnet responde em balões. Antes de cada ação que muda algo, um balão **aponta para o alvo** ("Vou clicar em 'Novo documento'") com **Permitir / Negar**.
4. Você permite; o app executa; o Sonnet vê a nova captura e segue.
5. Perguntas do Sonnet ("Qual das duas janelas?") aparecem num balão, e você responde falando ou digitando.
6. Perguntas sem ação ("o que tem nesta janela?") recebem só a resposta no balão.
7. `⌃⌥⌘.` ou o botão Parar interrompem tudo na hora.

## Decisões da F0 (recomendações aceitas pelo usuário)
| Tema | Decisão |
|---|---|
| Confirmação | Balão de confirmação para **toda** ação mutante (padrão `.all`), uma por vez (`disable_parallel_tool_use: true`) |
| API key | Campo no painel que grava no Keychain (serviço `dev.aeropilot.app`, conta `anthropic-api-key`) |
| Modo inicial | **Dry-run ligado** na primeira execução; um interruptor no painel liga a execução real (com aviso) |
| Fala | Push-to-talk: segurar `⌃⌥V` para ouvir, soltar para enviar |
| Envio | **Envio automático ao soltar** (`voice.autoSend = true`), se a transcrição não for vazia e o agente não estiver executando |
| Balão | Ancorado perto do ponto da ação, apontando para ele, sem cobri-lo |
| Voz de resposta | Opcional (`AVSpeechSynthesizer`, voz do sistema pt-BR), **desligada por padrão** |
| Sem reconhecimento on-device para o idioma | Voz desativada com aviso; o texto continua disponível. Reconhecimento via servidor da Apple **não** entra sem decisão explícita do usuário |
| Tarefas de teste | TextEdit, Calculadora e criar pasta no Finder dentro de `~/AeroPilotSandbox` |

## Escopo
| Peça | Versão reduzida de | Na F0 |
|---|---|---|
| Pacote, bundle, assinatura, app na barra de menus | T00 | **Completo** (inclui verificar `swift-testing` e o certificado "AeroPilot Dev") |
| Tipos de domínio e ports | T01 | Só o necessário: `InputAction` (membros suportados), `DisplayGeometry`, `ScreenPoint`, `AgentState` reduzido, `AgentEvent`, `UsageRecord`, `PriceTable` padrão, `LLMProviding` |
| ImageSizing e CoordinateMapper | T03 | Completos (sem `PerceptualHash`) |
| Wire types e cliente HTTP | T04, T05 | Requisição da spec 03 com `claude-sonnet-5-5`, `effort: "medium"`, toolset, `ask_user` e `open_application`; respostas por tipo de bloco; `thinking` preservado intacto; retries 429/5xx; `fallbacks` **desligado** |
| Keychain | T06 | Só a API key; settings mínimos em `UserDefaults` (`dryRun`, `voice.autoSend`, `voice.speakReplies`) |
| Permissões | T07 | Checagem de Acessibilidade, Gravação de Tela, Microfone e Fala com botões que abrem os Ajustes do Sistema |
| Captura | T08 | Display principal, sem janelas do AeroPilot (balões e painel nunca aparecem), redimensionada (1389×868 neste Mac) |
| Atuador | T09 | `CGEventActuator` + `DryRunActuator`; marca sintética `0xAE60`; cancelamento antes de cada evento; solta modificadores ao parar |
| Membros suportados | T09, T12 | `screenshot`, `left_click`, `right_click`, `double_click`, `mouse_move`, `type`, `key`, `scroll`, `wait`, `cursor_position`. **Demais membros:** `is_error` "Ação não suportada nesta versão." sem executar |
| Ferramentas próprias | T12 | `ask_user` (resposta por voz ou texto; timeout 120 s) e `open_application` (mutante → confirmação) |
| Apps bloqueados | T10 (parte) | Acesso às Chaves e gerenciadores de senha da lista D5: sem captura e sem ação; o balão avisa e a tarefa pausa |
| Loop | T13 | Máximo de **15 passos** e **3 minutos**; nota de intenção só de blocos `text`; histórico append-only; contagem de tokens e custo estimado |
| Painel | T15 (parte) | Popover da barra de menus: campo de texto, histórico da conversa, API key, interruptor dry-run/real, Parar, tokens e custo estimado da tarefa, "Nova conversa" |
| Balões | **novo** (base do T16 e do T19) | Ver "Balões" abaixo |
| Voz | T20 (parte) | Push-to-talk on-device da spec 06, com envio automático |
| Parar | T17 (parte) | Hotkey global `⌃⌥⌘.` e botão Parar; `Esc` só nega o balão de confirmação aberto |

## Balões
Janela `BubblePanel` (AppKit `NSPanel`):
- `.nonactivatingPanel`, `canBecomeKey == false`, `canBecomeMain == false`, nível acima das janelas normais, `collectionBehavior` com `.canJoinAllSpaces` e `.fullScreenAuxiliary`. **Nunca rouba o foco** do app em que você está.
- Pertence ao processo do AeroPilot, então a captura (que exclui as janelas do app) nunca o envia ao modelo.

Tipos de balão:

| Tipo | Conteúdo | Duração | Âncora |
|---|---|---|---|
| `transcript` | Sua fala transcrita | 2 s | Perto do ícone da barra de menus |
| `message` | Texto do Sonnet (blocos `text`) | 4 s + 50 ms por caractere, máx. 15 s; clique fecha | Perto do último ponto de ação, ou canto superior direito |
| `confirmation` | Ação legível ("Clicar em (412, 230) no TextEdit"), **texto completo** a digitar (`type`) ou atalho com ⌘⌥⌃⇧ (`key`), app sob o alvo, nota do agente rotulada "segundo o agente (não verificado)" ou o aviso "O agente não declarou o efeito pretendido", marcador no alvo, **Permitir / Negar** | Até decidir; nega sozinho em 60 s com contagem visível | Ponto da ação, com seta e um círculo no alvo |
| `question` | Pergunta do `ask_user` + "Responda falando (⌃⌥V) ou digitando" + campo | Até responder; 120 s → "Sem resposta (timeout)." | Centro superior da tela |
| `status` | "Ouvindo…", "Pensando…", "Parado", erros | Enquanto durar o estado | Perto do ícone da barra de menus |

Regras:
- **Fonte do texto:** só blocos `text` do modelo. Conteúdo de `thinking` nunca aparece (spec 03).
- **Posicionamento** (função pura `BubbleLayout.frame(for:target:screen:)`, testável): o balão fica a 24 pt do alvo, do lado com mais espaço, sem cobrir um quadrado de 80×80 pt centrado no alvo, e sempre dentro da área visível da tela.
- **Decisão:** o botão Permitir só fica ativo 1 s depois de o balão aparecer (`confirmation.allowDelay`). Atalhos temporários enquanto o balão está aberto: `⌘↩` permite, `Esc` nega (Carbon, registrados só nesse intervalo).
- **Execução imediata:** a ação aprovada executa logo após a decisão, exatamente como foi mostrada (mesma instância de `InputAction`).
- Um balão de confirmação por vez; nunca um balão para várias ações.
- Voz de resposta (se ligada): lê só balões `message` e `question`; nunca fala enquanto você está segurando o push-to-talk.

## Ordem interna (um PR por passo)
1. **F0.1 — Bootstrap (T00 completo):** `Package.swift`, bundle, assinatura, app na barra de menus, `swift-testing` verificado.
2. **F0.2 — Núcleo puro:** tipos mínimos, ImageSizing, CoordinateMapper, KeySpec dos tokens usados, wire types com fixtures golden.
3. **F0.3 — API:** cliente HTTP + adaptador; teste live opcional (`AEROPILOT_LIVE_TEST=1`); API key no Keychain e no painel.
4. **F0.4 — Mac:** permissões, captura, atuador com dry-run, apps bloqueados.
5. **F0.5 — Loop + balões:** loop reduzido, balões de mensagem, confirmação e pergunta, Parar, tokens e custo. **Primeiro uso real por texto.**
6. **F0.6 — Voz:** verificar `supportsOnDeviceRecognition` para pt-BR **neste Mac** (registrar o resultado no CHANGELOG), push-to-talk com envio automático, voz de resposta opcional.

## Limitações temporárias da F0 (aceitas pelo usuário)
Somam-se às [limitações conhecidas](../specs/07-safety-privacy.md#limitações-conhecidas) e só saem com o backlog completo:
1. **Sem revalidação S0×S1** (T11/T14): se a tela mudar entre o "Permitir" e a execução, a ação acontece mesmo assim. Mitigação: execução imediata, dry-run inicial e apps simples.
2. **Sem classificador de intervenções nem pausa por takeover** (T11/T14/T17): mexer no mouse durante a execução não pausa o agente; use Parar.
3. **Política mínima:** só apps bloqueados; sem as regras R2–R9 (campo de senha, atalhos perigosos, apps de alto risco). Como toda ação mutante é confirmada, a revisão é sua.
4. **Sem borda indicadora** (T19) e **sem log em arquivo** (T19): o estado aparece nos balões e no ícone.
5. **Sem escolha de modelo nem tela de uso** (T18): modelo fixo `claude-sonnet-5-5`; custo só da tarefa atual.

O painel mostra, na primeira execução, um aviso curto com estas limitações e a recomendação de testar em apps simples.

## Critérios de aceite
- [ ] `swift build` e `swift test` verdes; nenhum teste automatizado posta eventos, captura a tela ou usa microfone.
- [ ] `scripts/bundle.sh && open build/AeroPilot.app` mostra o ícone na barra de menus deste Mac.
- [ ] Em **dry-run**, o pedido do TextEdit (por texto) mostra os balões de cada ação e nada acontece na tela.
- [ ] Em **modo real**, o mesmo pedido cria o documento com o texto exato, com um balão de confirmação por ação mutante.
- [ ] Negar uma ação: nada executa; o Sonnet recebe "Negado pelo usuário." e explica no balão.
- [ ] Sem resposta em 60 s: a ação é negada.
- [ ] `⌃⌥⌘.` durante um `type` longo: a digitação para em menos de 200 ms e nenhuma tecla fica presa.
- [ ] Balões nunca roubam o foco (o cursor de texto do app continua onde estava) e não aparecem nas capturas (verificado com `debug.saveScreenshots` temporário ou inspeção da imagem em dry-run).
- [ ] Pergunta do Sonnet respondida por voz ou texto chega como `"Resposta do usuário: …"`.
- [ ] Voz: com reconhecimento on-device disponível, segurar `⌃⌥V`, falar e soltar envia o pedido; sem ele, a voz fica desativada com aviso e o texto funciona.
- [ ] Acesso às Chaves em primeiro plano: nenhuma captura enviada; o balão avisa.
- [ ] O painel mostra tokens e custo **estimado** da tarefa, com a data da tabela de preços.
- [ ] Calculadora (123 × 4) e pasta no Finder em `~/AeroPilotSandbox` funcionam em modo real.
- [ ] Resultado registrado em [09-testing.md](../specs/09-testing.md#resultados) com a anotação "F0".

## Testes automatizados
- `ImageSizingTests`, `CoordinateMapperTests`, `KeySpecTests` (tokens usados), golden de request/response.
- `BubbleLayoutTests`: o balão nunca cobre o quadrado do alvo, fica dentro da tela nos 4 cantos e em telas pequenas.
- `F0LoopTests` com `FakeLLM`, `FakeScreen`, `RecordingActuator` e um usuário roteirizado: sucesso simples; negação; timeout; membro não suportado → `is_error` sem executar; Parar no meio; limite de 15 passos; `thinking` nunca vira mensagem; nota só de `text`; ação executada idêntica à mostrada.
- `VoiceControllerTests` com `FakeSpeechInput`: parciais, final, envio automático, sem envio enquanto o agente executa (a fala fica como próxima mensagem e o balão avisa).

## Fora do escopo
Revalidação, classificador, takeover, overlay, log em arquivo, onboarding completo, escolha de modelo, tela de uso, escuta contínua, vídeo ao vivo da tela, vários monitores.

## Depois da F0
Siga o backlog a partir do T01. Em cada tarefa, o Sonnet amplia o código existente e marca só os critérios com evidência. A F0 adianta parte de: T00 (completo), T01, T03, T04, T05, T06, T07, T08, T09, T10, T12, T13, T15, T16, T17 e T20. O balão de confirmação da F0 é a base visual do cartão do T16.
