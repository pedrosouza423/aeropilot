# Como continuar o AeroPilot

Guia para retomar o projeto a partir do estado atual. O AeroPilot **não depende do Skydive**: o nome citado no README foi só uma inspiração de conceito, e nenhum código, marca ou material dele é usado. Para implementar, tudo o que é preciso está nas specs deste repositório.

Dependências externas previstas pela arquitetura:
- **Anthropic Messages API e modelos Claude** (modelo padrão do app: `claude-sonnet-5-5`, selecionável; ver D1): exigem conta, API key e conexão com a internet; o uso é cobrado pela API e as capturas de tela são enviadas a esse serviço ([ADR-0002](adr/0002-claude-computer-toolset-http.md), [ADR-0004](adr/0004-privacidade-sem-persistir-capturas.md), [ADR-0006](adr/0006-provedores-modelos-e-custo.md)).
- **Frameworks da Apple** do macOS 14+ (SwiftUI, AppKit, ScreenCaptureKit, CoreGraphics, Accessibility, Carbon, Speech, AVFoundation, Security) e o toolchain Swift das Command Line Tools ([ADR-0001](adr/0001-swift-nativo-swiftpm.md)).

Nenhum outro pacote ou serviço está previsto no MVP; acrescentar um exige um ADR.

## Avaliação de provedores e modelo local (2026-12-22)
Detalhes, fontes e a separação entre **evidências** e **hipóteses sem benchmark** estão em [specs/11-providers-models-cost.md](specs/11-providers-models-cost.md). Resumo:

| Opção | Conclusão | Onde entra |
|---|---|---|
| **Anthropic Sonnet 5.5** (`claude-sonnet-5-5`) | **Recomendada para o MVP.** Compatível com o desenho atual (toolset, `adaptive`, `tool_choice` auto, uma ação por turno). Opus 5.5 e Haiku 5.5 ficam selecionáveis após o teste de compatibilidade | T00–T21 |
| OpenAI (Responses API, ferramenta `computer`) | Integrável só com um adaptador novo; o protocolo é diferente (lista de ações por chamada, safety checks próprios) e não há controle documentado de uma ação por turno | Spike T22, adaptador T23 — condicionais, pós-MVP |
| Codex | Produto da OpenAI (Computer Use no app ChatGPT para desktop), **sem API documentada** para outro app usar; suporte a Mac Intel não documentado | Não integrar; pode ser usado à parte |
| Modelo local neste Mac | **Inviável como agente do MVP** (hipótese forte): o backend Metal do llama.cpp falha nesta GPU (evidência), a VRAM tem 4 GB e a estimativa é de dezenas de segundos a minutos por passo em CPU (hipótese). Nunca imposto | Benchmark opcional T24 (com instalação aprovada por você); adaptador experimental T25 |

Também previsto no MVP: **escolha de modelo** (Ajustes, com botão "Testar modelo") e **acompanhamento de uso e custo estimado** por tarefa, dia e mês, com teto opcional por tarefa (padrão US$ 2,00). Os valores são estimativas a partir de uma tabela de preços datada; o valor cobrado está no Console da Anthropic. **Nada no plano promete economia.**

Este Mac (MacBook Pro 16" 2019, i9-9980HK, 64 GB, Radeon Pro 5300M 4 GB) está no macOS 26 Tahoe, a **última versão principal para Macs Intel**; as atualizações de segurança devem continuar por cerca de três anos. Vale instalar a 26.7.4 por conta própria.

## Estado real (2026-12-22)
- **Repositório:** [github.com/pedrosouza423/aeropilot](https://github.com/pedrosouza423/aeropilot), branch `main` (abra a pasta onde você o clonou).
- **Só documentação.** Não existe código-fonte (`.swift`), `Package.swift`, script ou teste. Nada foi compilado, executado ou testado. Nenhuma dependência foi instalada.
- **Documentação commitada e mergeada** na `main` (PR #1). O plano da fatia fina F0 vem num PR seguinte.
- **Ambiente verificado:** MacBook Pro 16" 2019 (i9-9980HK, 64 GB, Radeon Pro 5300M 4 GB), macOS 26.7.3 (Intel), Swift 6.3 com **Command Line Tools apenas (sem Xcode)**. Ainda não foi verificado se `swift test` funciona com `swift-testing` nesse ambiente; isso é o primeiro passo do T00.
- **Próximo passo:** **F0 — Fatia fina** ([backlog/F0-fatia-fina.md](backlog/F0-fatia-fina.md)), começando pelo F0.1 (que é o T00 inteiro). Protótipo conversacional: você fala (push-to-talk), o Sonnet responde em balões na tela e cada ação passa por um balão de confirmação. Nenhuma tarefa foi iniciada.

## Pendências e decisões em aberto
| Item | Situação | Onde |
|---|---|---|
| D1 — modelo e effort padrão | Aberta; padrão provisório **Sonnet 5.5 / `medium`**; decidir após medir sucesso, tokens e custo no T21 | [specs/00-overview.md](specs/00-overview.md#decisões-em-aberto) |
| D2–D6 — atalhos, voz, log, listas de apps, assinatura | Abertas, com padrões provisórios | idem |
| D7 — `fallbacks` server-side | Validar na doc viva durante o T05 | idem |
| D8 — modo de confirmação | **Decidida:** revisar toda ação mutante | idem |
| D9 — segundo provedor (OpenAI) | Fora do MVP; decidir após o spike T22, se você autorizar | idem |
| D10 — modelo local | Fora do MVP; benchmark T24 só se você aprovar a instalação | idem |
| D11 — teto de gasto estimado por tarefa | Padrão US$ 2,00, editável ou desligável | idem |
| D12 — Codex como backend | **Decidida:** não integrar (sem API documentada) | idem |
| Certificado "AeroPilot Dev" | Passo manual seu (Acesso às Chaves), documentado no T00 | [backlog/T00-bootstrap.md](backlog/T00-bootstrap.md) |
| `swift-testing` nas CLT | Verificar no T00; fallback para XCTest | idem |
| API key da Anthropic | Necessária a partir do T05 (testes live opcionais) e do T18 (onboarding e teste de modelo, que custa centavos) | — |
| Preços na tabela local | Copiados da página de preços em 2026-12-22; reconfira antes do T13/T18 | [specs/11-providers-models-cost.md](specs/11-providers-models-cost.md#21-anthropic-claude-messages-api--computer_toolset_20260801) |

## Onde ler
| O quê | Arquivo |
|---|---|
| Regras para o agente de código | [../CLAUDE.md](../CLAUDE.md) |
| Visão, premissas, decisões, mapa das specs | [specs/00-overview.md](specs/00-overview.md) |
| Specs 01–11 | [specs/](specs/) (produto, arquitetura, loop, interfaces, percepção e atuação, voz, segurança, NFR, testes, roadmap, provedores/modelos/custo) |
| Provedores, modelos, modelo local, uso e custo | [specs/11-providers-models-cost.md](specs/11-providers-models-cost.md) |
| Segurança (leitura obrigatória antes de T10–T16) | [specs/07-safety-privacy.md](specs/07-safety-privacy.md) |
| Decisões de arquitetura | [adr/0001](adr/0001-swift-nativo-swiftpm.md) a [adr/0006](adr/0006-provedores-modelos-e-custo.md) |
| Backlog ordenado, dependências, DoD, rastreabilidade | [backlog/README.md](backlog/README.md) |
| Histórico de mudanças nas specs | [specs/CHANGELOG.md](specs/CHANGELOG.md) |

## Passo a passo no VS Code com o Claude Code
1. **Abra a pasta do repositório** no VS Code e abra o painel do Claude Code.
2. **Atualize a `main`:** `git switch main && git pull`.
3. **Selecione o Sonnet:** no Claude Code, digite `/model` e escolha o Sonnet mais recente. Isso define o modelo que **escreve o código**; o modelo que o **app** usa em execução (`claude-sonnet-5-5` por padrão) é outra configuração, definida nas specs e nos Ajustes do app.
4. **Descubra a próxima tarefa:** em [backlog/README.md](backlog/README.md), siga a ordem da tabela e pegue a **primeira tarefa cujos critérios de aceite ainda não estão todos marcados** e cujas dependências estão concluídas. Hoje é a **F0** (passos F0.1–F0.6, um PR cada); depois dela, o T01. As tarefas **T22–T25 são condicionais**: só comece se você decidir, depois do T21.
5. **Cole o prompt abaixo** no primeiro chat; nos seguintes, peça só "continue no próximo passo".
6. **Teste cada etapa:** ao fim da tarefa, rode você mesmo no terminal `swift build` e `swift test` (e, a partir do T00, `scripts/bundle.sh && open build/AeroPilot.app` quando a tarefa envolver o app). Para tarefas com critérios manuais, execute-os e anote o resultado no arquivo da tarefa.
7. **Revise o resultado:** leia o diff (`git diff`), confira se cada critério de aceite marcado tem evidência real (teste que passou ou verificação manual feita) e se a spec ou o CHANGELOG foram atualizados quando houve divergência. Se quiser, peça uma revisão com `/code-review`.
8. **Commit por tarefa** (`Txx: resumo`), só depois da revisão. Então volte ao passo 4.

Cuidados:
- Testes automatizados não devem mover o mouse, digitar ou capturar a tela. Para experimentar o app, use o **dry-run** e, de preferência, um usuário macOS de teste.
- Se o Sonnet propuser instalar algo, como Xcode ou pacotes, avalie antes: o plano prevê só frameworks da Apple, e qualquer dependência exige um ADR.
- Não marque critérios como concluídos sem evidência.
- Testes live (`AEROPILOT_LIVE_TEST=1`) e o botão "Testar modelo" fazem chamadas pagas. Rode-os só quando quiser e confira o uso no Console da Anthropic.
- Não instale runtimes de modelo local (llama.cpp, Ollama etc.) fora do T24 aprovado.

## Prompt para colar no Sonnet
```
Você vai continuar o AeroPilot. Até agora só existe documentação: confira o estado real com git status e a lista de arquivos, e não presuma que algo foi implementado ou testado.

1. Leia CLAUDE.md, docs/CONTINUAR.md, docs/specs/00-overview.md, docs/backlog/README.md e docs/backlog/F0-fatia-fina.md.

2. Organize o trabalho no GitHub com o gh. Antes de criar qualquer coisa, me mostre a lista e espere a minha aprovação.
   - Milestone "F0 — Fatia fina": uma issue por passo F0.1 a F0.6, com os critérios de aceite da F0 que cada passo cobre.
   - Milestones dos sprints, uma issue por tarefa ("Txx: <nome>", link para docs/backlog/Txx-*.md, dependências e critérios como checklist):
     Sprint 1: T01, T02, T03, T04, T06, T07 · Sprint 2: T05, T10, T11, T12, T13 · Sprint 3: T08, T09, T14, T15, T16, T17, T18 · Sprint 4: T19, T20, T21.
     O T00 é coberto pelo F0.1. Não crie issues para T22–T25.
   - Labels: f0, sprint-N e area (core, api, mac, ui, voz).

3. Depois da aprovação, comece pelo F0.1 e siga um passo por vez:
   - crie uma branch por issue (ex.: f0-1-bootstrap);
   - leia só as seções de spec que o passo cita; respeite as limitações temporárias da F0 e nada além do escopo dela;
   - não instale dependências nem crie .xcodeproj; nenhum teste automatizado posta eventos, captura a tela ou usa o microfone;
   - rode swift build e swift test e mostre a saída real; marque um critério só com evidência; critérios manuais ficam para eu verificar, com instruções passo a passo;
   - commits atômicos com mensagem "F0.x: <resumo>" (ou "Txx: <resumo>" no backlog) e um PR com "Closes #N".

4. Ao terminar cada passo, pare e me mostre: o que mudou, a saída dos testes, o que eu devo testar à mão neste Mac e os riscos. Não faça merge; eu reviso e faço o merge.
```
