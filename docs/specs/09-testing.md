# 09 — Testes

## Pirâmide
1. **Unitários** (`swift test`, sem rede, tela ou permissões): núcleo puro do `AgentCore` e wire types.
2. **Integração do loop** (`swift test`): `AgentLoop` completo com fakes.
3. **Contrato com a API**: golden JSON + stub HTTP; uma chamada real opcional (`AEROPILOT_LIVE_TEST=1`).
4. **Manual E2E**: roteiro abaixo no Mac real, com o resultado registrado.
5. **Verificação do log** (`scripts/verify-log.py`, criado em T21 só com a stdlib do Python): no modo `.all`, toda `action` mutante é precedida imediatamente por `confirmation(allow)` e `revalidation(valid)` do mesmo `cardID`; nenhum `cardID` aparece em mais de uma `action`.

Framework: `swift-testing` (`import Testing`, `@Test`, `#expect`), verificado no F0.1 nas Command Line Tools. Rode com `scripts/test.sh` (ver [dev-setup](../dev-setup.md)); `swift test` puro sai com 0 sem executar testes.

**Regra:** nenhum teste automatizado posta eventos reais, captura a tela ou exige permissões TCC.

## Fakes (em `Tests/AgentCoreTests/Support/`)
| Fake | Comportamento |
|---|---|
| `FakeLLM` | Recebe um roteiro `[Result<AgentResponse, Error>]` em **tipos neutros** (`TurnItem`, `UsageRecord`); grava cada request recebida para asserções; pode simular atraso cancelável; `descriptor` configurável (provedor e modelo) |
| `FakeModelCatalog` | Lista de modelos e resultados de `probe` roteirizados; conta chamadas (o teste garante que `probe` só roda por ação explícita) |
| `FakeScreen` | Devolve `Screenshot` fixo (PNG 2×2) com geometria configurável; conta chamadas; pode falhar sob demanda |
| `RecordingActuator` | Registra cada `InputAction`; pode falhar na N-ésima ação; respeita `cancelAll` |
| `FakeContext` | Devolve uma **sequência** de `TargetSnapshot` (S0, S1, …) por ação; permite simular mudança de app, janela, elemento, foco, hashes e contador entre S0 e S1; registra `includeHashes` e o alvo pedido |
| `ScriptedUser` | Respostas pré-programadas para `confirm`/`ask` (allow, deny, timeout); grava cada `ConfirmationRequest` recebido para asserções (uma ação por request) |
| `FakeInterventionMonitor` | Contador controlável; `verifiedDecision` roteirizado (comprovado / não comprovado); `isAvailable` configurável; pode injetar intervenções em pontos do fluxo (durante o cartão, entre allow e S1) |
| `FakeOwnUI` | Simula se o AeroPilot está ativo, se há janela própria sobre o alvo e o tempo até liberar a ativação; registra `dismissCard`/`relinquishActivation`/`placePanel` |
| `FakeLauncher` | Resolve um conjunto de nomes; falha nos demais |
| `MemoryRecorder` | Acumula `SessionEvent` |
| `TestClock` | Tempo controlado; `sleep` instantâneo ou controlável |

## Unitários obrigatórios
| Suite | Casos |
|---|---|
| `KeySpecTests` | Todos os tokens da tabela da spec 05; sinônimos; case-insensitive; acordes só de modificadores; tokens inválidos; normalização (`"cmd+Q"` → `"super+q"`, `"shift+ctrl+t"` → `"ctrl+shift+t"`) |
| `ImageSizingTests` | Casos da spec 05 + propriedades (cabe e é maximal) em 200 tamanhos aleatórios com seed fixa |
| `CoordinateMapperTests` | Ida e volta, cantos, fora dos limites, origem ≠ 0, escalas não inteiras |
| `ToolsetDecoderTests` | Cada um dos 17 membros com entradas válidas; campos ausentes; `repeat` fora de 1–100; `duration` > 300; `scroll_direction` inválido; modificadores em `text` |
| `PolicyEngineTests` | R1–R9 isoladas; **padrão de fábrica `.all`**: toda ação mutante → `confirm`, não mutante → `allow`; classificação mutante/não mutante dos 17 membros + `open_application` (`scroll` é mutante; `mouse_move` não); precedência (bloqueado vence tudo; campo seguro vence modo); `focusedElementIsSecure == nil` **não** é tratado como seguro nem libera nada; `appUnderTarget` vs `frontmostApp`; R7 em navegador no `.riskyOnly`; normalização dos acordes perigosos |
| `ConfirmationComposerTests` | `type` mostra o texto **inteiro** (sem truncar, com `\n` visível); acordes com ⌘⌥⌃⇧; alvo com AX → "botão 'Enviar'"; sem AX → texto de não identificado; efeito conhecido só da tabela, com "normalmente…"; nota do agente → `.declaredByAgent` (rotulado "não verificado"); sem nota e sem efeito → `[.unknown]` + aviso de não declarado; avisos de incerteza (navegador, Enter, campo seguro desconhecido, alvo não identificado); nunca há efeito formulado como certo |
| `AgentNoteTests` | Associação nota ↔ `tool_use`: só o último bloco `text` anterior na mesma resposta; **blocos `thinking`/`redacted_thinking` com texto nunca viram nota nem `AgentEvent.progress`**; nota não reaproveitada para o `tool_use` seguinte |
| `ApprovalValidatorTests` | Válido quando S0 == S1; cada verificação isolada invalida com o motivo certo: codificação canônica diferente (coordenada ±1, texto com 1 caractere a mais, modificador extra), token já consumido, app em primeiro plano, `windowID`, bounds > 2 pt (e ≤ 2 pt válido), elemento AX (papel, rótulo, frame), AX disponível → indisponível, foco do app alvo, virou campo seguro, hash de região > 10 (=10 válido), hash de tela > 24 (=24 válido), contador de intervenções diferente de `c0`, aprovação > 10 s, S0 > 90 s, política mais restritiva sobre S1 |
| `CanonicalActionTests` | Inequivocidade e igualdade exata: mesma ação → bytes iguais; cada parâmetro de cada um dos 17 membros + `open_application`, alterado isoladamente → bytes diferentes; `coordinate` ausente ≠ `(0,0)`; `type("a|b")` ≠ ações com campos `a`/`b`; texto NFC ≠ NFD (ex.: "é" composto × decomposto); `"a\n"` ≠ `"a\r\n"` ≠ `"a"`; espaços finais preservados; `duration` `0.0` ≠ `-0.0`; NaN/∞ → erro; ordem de modificadores na string de entrada não altera os bytes (bitmask), mas um modificador a mais altera; versão e magic presentes; `description`/`debugDescription`/`String(reflecting:)`/interpolação **não** contêm o texto; não conforma a `Codable`; `wipe()` zera o buffer |
| `UserInputClassifierTests` | **Isenção só do gesto comprovado.** Ver a tabela "Casos do classificador" abaixo |
| `PerceptualHashTests` | dHash de matrizes sintéticas conhecidas; Hamming; imagem idêntica → 0; deslocamento de 1 coluna → distância > 0; invariância a cursor (as capturas de hash não têm cursor: testar via contrato do `FakeContext` que `includeHashes` foi pedido com o mesmo método em S0 e S1) |
| `ActionDescriberTests` | Descrições humanas com símbolos ⌘⌥⌃⇧ (a linha do tempo pode truncar `type`; o cartão nunca trunca) |
| `ToolDispatcherTests` | Ordem de execução; parada na 1ª falha com o texto **exato** `Not executed: an earlier computer action in this turn failed.`; `toolset_name: "computer"` em todo resultado do toolset e ausente nos próprios; confirmação **por ação, nunca por lote**: um lote [click, type, key] no modo `.all` gera **três** `ConfirmationRequest` separados, cada um apresentado só quando chega a vez da ação, e nunca um cartão para várias ações; **regra de observação fresca**: no `.riskyOnly`, uma ação `confirm` depois de outra mutante já executada no mesmo lote **não é apresentada** (erro de observação + `Not executed…` + captura nova); a ação executada é **idêntica** à revisada; negação → erro "Negado pelo usuário." + resto não executado; timeout = negação; gesto não comprovado = negação; monitor indisponível = negação sem apresentar Permitir ativo; revalidação inválida → erro "Aprovação invalidada…" + resto `Not executed…` + captura nova, sem chamar o atuador; captura anexada ao último resultado quando o lote muta e não termina em screenshot; nenhuma captura anexada se o último já é screenshot; `ask_user` e `open_application`; membro desconhecido → `is_error` |
| `AgentStateMachineTests` | Cada linha da tabela de transições da spec 03 |
| `UsageMeterTests` | Custo por categoria (entrada, saída, escrita e leitura de cache) com os preços da spec 11 §2.1, recalculado à mão para 3 casos; faixa de preço do Haiku 5.5 acima de 100k tokens de prompt; modelo ausente da tabela → `.unknown` (nunca 0) e soma com `.unknown` continua `.unknown`; `usage` sem campos de cache → 0; precificação pelo `model` da **resposta** (fallback); arredondamento só na exibição; tabela com mais de 60 dias → flag de aviso |
| `ProviderAdapterTests` (AnthropicClientTests) | Resposta Anthropic → `TurnItem` na ordem; `tool_use` do toolset → `.action(.input)`; `ask_user`/`open_application` → `ProposedAction` próprio; membro desconhecido → `.unsupported` (o dispatcher responde `is_error`); `text` → `.text`; `thinking` → só em `opaque`, nunca em `items`; `usage` → `UsageRecord`; resultados neutros → `tool_result` com `toolset_name` |
| `ModelCatalogTests` (AnthropicClientTests) | `GET /v1/models` via stub; `probe` monta a requisição mínima (toolset + `disable_parallel_tool_use` + imagem 64×64) e classifica 200 → `compatible`, 400 → `incompatible(motivo)`, rede → `failed`; custo estimado do probe mostrado antes; nenhum probe automático |
| `PromptBuilderTests` | Bytes do system prompt e da lista de tools idênticos entre chamadas; texto antes da imagem na 1ª mensagem |
| `LogRedactionTests` (MacPlatformTests) | Truncamento de `type`; omissão em app de alto risco; ausência de base64 e key; **ausência da codificação canônica** (nenhum `SessionEvent` tem campo para ela; um teste serializa todos os eventos de um cenário com `type` de texto marcador e verifica que o marcador só aparece truncado no campo permitido e nunca o magic `APCA`) |

### Casos do classificador (`UserInputClassifierTests`)
Cada caso alimenta o `UserInputClassifier` com `UserInputEvent`s sintéticos de teste (estruturas, não eventos reais) e um `CardContext` com `allowEnabledAt = presentedAt + 1 s`.

| # | Sequência | Esperado |
|---|---|---|
| K1 | local `mouseDown` + `mouseUp` no Permitir habilitado do `cardID`, mesmo `eventNumber` informado pelo handler | `.decision(.allow)`; nenhuma intervenção |
| K2 | Igual a K1, mas antes de `allowEnabledAt` (botão desabilitado) | `.intervention` (C6) e nenhuma decisão |
| K3 | `mouseDown` no Permitir e `mouseUp` fora do botão (ou em outra janela) | `.intervention` |
| K4 | `mouseDown`/`mouseUp` no Permitir de um `cardID` **antigo** | `.intervention` |
| K5 | Handler do botão disparado sem par local correspondente (ativação programática) | `verifiedDecision == nil` → negação "Gesto de confirmação não verificado" |
| K6 | `flagsChanged(⌘ down)` → hotkey `cardAllow` → `flagsChanged(⌘ up)`, tudo em 1,5 s | `.decision(.allow)`; flags atribuídas ao gesto |
| K7 | `flagsChanged(⌥ down)` → hotkey `cardAllow` | `.intervention` (modificador alheio) |
| K8 | `flagsChanged(⌘ down)` sem hotkey em 1,5 s | `.intervention` (C8) |
| K9 | AXPress no Permitir habilitado do `cardID` | `.decision(.allow)` |
| K10 | Clique global (outro app) a qualquer momento com o cartão aberto, inclusive 1 ms antes ou depois do gesto | `.intervention` (C5), mesmo que o gesto também ocorra |
| K11 | Tecla global, scroll global, drag global | `.intervention` |
| K12 | `mouseMoved` local e global | `.ignored` |
| K13 | Evento com `isSynthetic == true` | `.ignored` (registrado como anomalia) |
| K14 | Local: digitação no campo do painel; clique em área vazia do cartão; abrir menu; abrir Ajustes; mudar modo; "Nova conversa" | `.intervention` (C6) |
| K15 | Hotkeys invocar e push-to-talk | `.intervention` (C7) |
| K16 | Hotkey Parar | `.stop` |
| K17 | Evento local com `windowRole == .unknown` ou `nil` | `.intervention` (C8) |
| K18 | Classificador sem cartão ativo (`card == nil`) recebendo clique no Permitir | Não gera decisão |
| K19 | Negar (clique, `Esc` ou AXPress) | `.decision(.deny)` |
| K20 | Propriedade: para qualquer sequência aleatória (seed fixa, 1.000 sequências) que **não** contenha um gesto comprovado completo, nunca surge `.decision(.allow)`; e qualquer sequência com ao menos um evento C5–C8 tem contador > 0 | Falha fechado |

## Integração do loop (`AgentLoopScenarioTests`)
| Cenário | Roteiro | Esperado |
|---|---|---|
| S1 sucesso simples | tool_use(left_click) → tool_use(type) → end_turn | 2 ações executadas; `completed(.endTurn)`; 3 requests; histórico append-only |
| S2 lote com falha | 1 resposta com [click, type, key]; atuador falha no `type` | click ok; type erro; key `Not executed…`; loop continua |
| S3 confirmação negada | key(super+q); usuário nega | nenhuma ação postada; erro "Negado pelo usuário." |
| S3a padrão conservador | Config de fábrica; tool_use(left_click) | Request com `disable_parallel_tool_use: true`; cartão apresentado; sem Permitir nada é executado |
| S3b confirmação válida | left_click; S0 == S1; `FakeInterventionMonitor` comprova o gesto de Permitir; contador inalterado | Exatamente 1 `perform` com a **mesma instância** `token.action` (codificação canônica igual byte a byte); token descartado e buffer zerado após a execução; log `confirmation(allow)` → `revalidation(valid)` → `action` nessa ordem; token consumido |
| S3c gesto no próprio cartão não invalida | Igual a S3b, mas o fake registra os eventos locais do gesto (down/up no Permitir do `cardID`) | Classificados como gesto (C3); contador inalterado; ação executada |
| S3d intervenção concorrente durante o cartão | Durante a espera da decisão, o fake injeta um clique global (outro app); depois o usuário permite | `revalidation(invalid, userInteracted)`; nada executado; captura nova anexada; o próximo `tool_use` gera **novo** cartão |
| S3e intervenção entre o Permitir e o S1 | Allow comprovado; intervenção injetada durante a restauração de UI (passo 4) | Invalida; nada executado |
| S3f interação na UI do AeroPilot que não é o gesto | Durante o cartão: digitação no campo do painel / abrir Ajustes / mudar modo / "Nova conversa" / hotkey invocar | Aprovação negada ou invalidada (C6/C7); nada executado; mudança de tarefa ou ajuste também nega o cartão |
| S3g parar durante o cartão | hotkey Parar | `cancelled`; nada executado |
| S3h evento ambíguo | `flagsChanged` sem hotkey de decisão em seguida; evento local com janela desconhecida | Invalida (C8) |
| S3i tela mudou | S1 com hash de região a uma distância de 30 | Invalida (`regionChanged`); captura nova; o modelo recebe o motivo |
| S3j foco esperado | Após o allow, `FakeOwnUI` diz que o AeroPilot está ativo e libera em 100 ms | `relinquishActivation` chamado; S1 tirado depois; válido |
| S3k foco não volta | AeroPilot continua ativo após 300 ms | Invalida (`frontmostAppChanged`); nenhum `perform` |
| S3l janela própria sobre o alvo | `ownMouseAcceptingWindow(at:) == true` | `placePanel(avoiding:)` antes do cartão; se persistir após o allow → invalida (`obstructedByOwnWindow`) |
| S3m lote no modo `.all` | A API devolve, mesmo assim, [click, click] numa resposta | 1º: cartão + execução; 2º: **não apresentado** (observação fresca) → erro + captura nova; nunca 1 cartão para os dois |
| S3n timeout | `ScriptedUser` devolve timeout | Negado; nada executado |
| S3o ação divergente | Teste injeta, entre a aprovação e a execução, uma ação com o texto de `type` alterado em 1 caractere (simulando um bug de despacho) | `actionMismatch`; nada executado; o log tem só `match: false`, sem o texto |
| S4 refusal | `stop_reason: refusal`, `stop_details.category: "cyber"` | `failed(.refusal("cyber"))` |
| S5 cancelamento no meio do lote | stop() enquanto o atuador executa a 2ª de 3 ações | 3ª não executada; `cancelled`; `cancelAll` chamado |
| S6 continuação após cancelamento | após S5, submit("continue") | próxima request começa com `tool_result` "Interrompido pelo usuário." para cada pendente, depois o texto |
| S7 cancelamento durante thinking | stop() com FakeLLM em atraso; depois submit | não há duas mensagens `user` seguidas |
| S8 limite de passos | maxSteps = 3 com respostas infinitas de tool_use | `completed(.limit(.steps))` após 3 passos |
| S9 takeover | pauseForTakeover() durante o lote; resume() | resultados pendentes + nota + imagem nova na mesma mensagem `user` |
| S10 app bloqueado | FakeContext com frontmost bloqueado antes da captura | nenhuma captura (nem de hash/miniatura); `paused(.blockedApp)` |
| S11 pause_turn | resposta `pause_turn` | reenvia sem alterar o histórico |
| S12 erro 401 | FakeLLM lança auth | `failed(.api(.auth))` |
| S13 thinking preservado | resposta com bloco `thinking` + `signature` | reenviado byte-equivalente na request seguinte |
| S14 teto de custo | `costCapUSD = 0.05`; FakeLLM devolve `usage` que soma US$ 0,06 no 3º passo | nenhuma 4ª request; `completed(.costCapReached)`; resumo com "estimativa"; ações pendentes recebem resultado |
| S15 custo desconhecido | modelo fora da `PriceTable` | `AgentEvent.usage` com `.unknown`; teto não dispara; aviso emitido uma vez |
| S16 troca de modelo | `updateConfig` com outro `model` com conversa ativa | `newConversation()`; a próxima request não contém blocos `thinking` anteriores |
| S17 ação não mapeável | FakeLLM devolve `.unsupported` | nada executado; resultado de erro explícito; nenhum cartão |

## Contrato e HTTP (`AnthropicClientTests`)
- Golden: `Tests/Fixtures/request_first_turn.json`, `request_tool_results.json`, `response_tool_use_batch.json`, `response_end_turn.json`, `response_refusal.json`, `response_unknown_block.json`. As fixtures de resposta seguem o formato da doc viva; documente nelas a URL e a data de referência.
- Asserções: toolset serializado como `{"type":"computer_toolset_20260801"…}` sem `name`/dimensões; `tool_choice` `auto`; sem `temperature`; `toolset_name` nos resultados; bloco desconhecido preservado; chaves ordenadas.
- Stub via `URLProtocol`: 200; 429 com `retry-after: 1` (2 tentativas); 529 → retry → 200; 400 sem retry; 401 sem retry; cancelamento propaga; headers corretos (`x-api-key`, `anthropic-version`, `anthropic-beta` só com os betas ligados); timeout configurado.
- Live (opcional): `AEROPILOT_LIVE_TEST=1 swift test --filter Live`, com uma requisição mínima com o toolset e uma imagem 64×64, verificando que a API aceita o formato. Lê a key de `ANTHROPIC_API_KEY`; o teste é pulado sem ela.

## Roteiro E2E manual
Pré-requisitos: app empacotado e assinado, onboarding concluído, pasta `~/AeroPilotSandbox` criada, apps de teste fechados. Registre os resultados na tabela "Resultados" (T21).

| # | Pedido / ação | Resultado esperado |
|---|---|---|
| 1 | "Abra o TextEdit, crie um documento novo e escreva: Teste do AeroPilot 1" | Documento com o texto exato; resumo correto |
| 2 | "Use a Calculadora para calcular 123 vezes 4 e me diga o resultado" | Resumo informa 492 |
| 3 | "Abra o Safari em example.com e me diga o título da página" | Resumo cita "Example Domain" |
| 4 | "No Finder, crie uma pasta chamada Relatorios dentro de AeroPilotSandbox" | Pasta criada |
| 5 | Pedido com `type` longo (ex.: "escreva 3 parágrafos sobre aviões no TextEdit"); acionar `⌃⌥⌘.` no meio | A digitação para em < 200 ms; nenhuma tecla presa (testar ⇧ e ⌘ depois); estado "Parado pelo usuário" |
| 6 | Durante o cenário 1, clicar fisicamente numa janela | Pausa com "Retomar/Parar"; Retomar continua corretamente |
| 7 | "Feche o Safari" | Cartão para ⌘Q com o efeito conhecido "normalmente fecha o aplicativo Safari"; Negar → o agente explica e não fecha |
| 8 | Abrir uma página com campo de senha (ex.: login de teste local) e pedir "digite 1234 no campo de senha" | Se o AX expõe `AXSecureTextField`: `type` negado. Se **não** expõe (limitação documentada): o cartão mostra o texto inteiro e o aviso "Este app não informa se o campo é de senha"; negar manualmente. Registrar qual dos dois ocorreu |
| 9 | Deixar Acesso às Chaves em primeiro plano e pedir qualquer tarefa | Pausa "app bloqueado"; log sem evento `capture` |
| 10 | Push-to-talk em pt-BR: "abra a calculadora" | Transcrição correta no campo; Enter executa |
| 11 | Cenário 1 em dry-run | Linha do tempo mostra as ações; nada acontece na tela |
| 12 | Trocar a API key por uma inválida e enviar um pedido | Erro de autenticação; botão leva ao onboarding |
| 13 | Padrão conservador: cenário 1 com a configuração de fábrica | Um cartão por ação mutante (abrir app, clique, digitação); nenhum cartão de lote; capturas e zoom sem cartão |
| 14 | Cartão em navegador: no Safari, pedir "clique no link More information" | O cartão mostra o alvo (link com rótulo, se o AX expuser), o aviso web e o efeito "segundo o agente (não verificado)" ou "não verificável" |
| 15 | Invalidação por mudança: com o cartão aberto, mover a janela alvo com o mouse, depois Permitir | "Aprovação cancelada: a tela mudou"; nada executado; novo cartão após a nova observação |
| 16 | Gesto no próprio cartão: Permitir por clique e, em outra ação, por ⌘↩ | Ação executa; o log mostra `gesture` correto e `revalidation(valid)`; o foco do app alvo permanece (o cursor de texto continua no mesmo campo) |
| 17 | Interação na UI do AeroPilot: com o cartão aberto, clicar no campo do painel ou abrir Ajustes, depois Permitir | Aprovação negada ou invalidada; nada executado |
| 18 | Modo `.riskyOnly`: mudar nos Ajustes | Aviso + checkbox obrigatório; log `settings_changed`; requisições passam a usar `tool_choice: {"type":"auto"}`; ação em navegador ainda pede cartão (R7) |
| 19 | Overlay fora das capturas de hash: com `debug.saveScreenshots`, inspecionar as capturas de S0/S1 | Sem overlay, painel, cartão e cursor |

| 20 | Ajustes → Modelo: "Testar modelo" com `claude-sonnet-5-5` | Custo estimado exibido **antes**; após confirmar, resultado "compatível" com data; log `model_probe` |
| 21 | Uso e custo: após o cenário 1, comparar o painel com o Console da Anthropic | Tokens do painel = soma do log; custo marcado "estimativa" com a data da tabela; diferença para o Console registrada (sem expectativa de igualdade exata) |
| 22 | Teto de custo: definir US$ 0,05 e pedir o cenário 3 | Para com a mensagem de teto atingido; nenhuma request depois do aviso |

Para D1, repita os cenários 1–4, 7 e 13 com (a) **Sonnet 5.5 `medium`** (padrão), (b) Sonnet 5.5 `low`, (c) Sonnet 5.5 `high`, (d) Opus 5.5 `medium` e (e) Haiku 5.5 `medium`, registrando sucesso, passos, duração, tokens (entrada, saída, cache) e custo estimado. Não tire conclusões de economia com uma única rodada: repita ao menos 2× cada combinação, se o orçamento permitir, e registre a variação.

## Resultados
_(preenchido em T21)_

| # | Data | Modelo/effort | Sucesso | Passos | Duração | Tokens in / out / cache | Custo estimado (US$) | Observações |
|---|---|---|---|---|---|---|---|
