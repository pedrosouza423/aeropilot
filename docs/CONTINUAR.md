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
- **Repositório:** `/Users/pedro.souza423/Documents/GitHub/aeropilot` (branch `main`).
- **Só documentação.** Não existe código-fonte (`.swift`), `Package.swift`, script ou teste. Nada foi compilado, executado ou testado. Nenhuma dependência foi instalada.
- **Nada foi commitado.** O único commit é o inicial (`9a7511a`). Estão pendentes de commit: `README.md` (modificado), `CLAUDE.md` e todo o diretório `docs/` (novos).
- **Ambiente verificado:** MacBook Pro 16" 2019 (i9-9980HK, 64 GB, Radeon Pro 5300M 4 GB), macOS 26.7.3 (Intel), Swift 6.3 com **Command Line Tools apenas (sem Xcode)**. Ainda não foi verificado se `swift test` funciona com `swift-testing` nesse ambiente; isso é o primeiro passo do T00.
- **Próxima tarefa:** **T00 — Bootstrap** ([backlog/T00-bootstrap.md](backlog/T00-bootstrap.md)). Nenhuma tarefa do backlog foi iniciada.

## Pendências e decisões em aberto
| Item | Situação | Onde |
|---|---|---|
| Commit da documentação | Pendente: você decide quando commitar | `git status` |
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
1. **Abra a pasta** `/Users/pedro.souza423/Documents/GitHub/aeropilot` no VS Code e abra o painel do Claude Code.
2. **(Opcional, recomendado)** Faça o commit da documentação antes de começar, para separar specs e código: `git add CLAUDE.md README.md docs && git commit -m "Specs, ADRs e backlog do MVP"`.
3. **Selecione o Sonnet:** no Claude Code, digite `/model` e escolha o Sonnet mais recente. Isso define o modelo que **escreve o código**; o modelo que o **app** usa em execução (`claude-sonnet-5-5` por padrão) é outra configuração, definida nas specs e nos Ajustes do app.
4. **Descubra a próxima tarefa:** em [backlog/README.md](backlog/README.md), siga a ordem da tabela e pegue a **primeira tarefa cujos critérios de aceite ainda não estão todos marcados** e cujas dependências estão concluídas. Hoje é o **T00**. As tarefas **T22–T25 são condicionais**: só comece se você decidir, depois do T21.
5. **Cole o prompt abaixo** trocando `Txx` pela tarefa.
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
Você vai implementar o AeroPilot a partir das specs deste repositório. Ainda pode não haver nenhum código: confira o estado real com git status e com a lista de arquivos, e não presuma que algo foi implementado ou testado.

1. Leia CLAUDE.md, docs/CONTINUAR.md, docs/specs/00-overview.md e docs/backlog/README.md.
2. Trabalhe só na tarefa Txx (docs/backlog/Txx-*.md). Confirme que as dependências dela estão concluídas; se não estiverem, pare e me diga.
3. Leia apenas as seções de spec e ADR que a tarefa cita. Para T10–T16, leia também docs/specs/07-safety-privacy.md por inteiro. Se a tarefa tocar em provedor, modelo, uso ou custo, leia docs/specs/11-providers-models-cost.md e o ADR-0006; o MVP usa só a Anthropic (padrão claude-sonnet-5-5) e T22–T25 são condicionais.
4. Implemente seguindo a spec. Não instale dependências nem crie .xcodeproj. Nunca prometa economia de custo em textos ou docs. Se precisar divergir, atualize a spec e o docs/specs/CHANGELOG.md.
5. Rode swift build e swift test e mostre a saída real. Marque um critério de aceite só com evidência; critérios manuais ficam desmarcados com instruções para eu verificar.
6. Termine com: o que mudou, a saída dos testes, os critérios pendentes e os riscos. Não faça commit sem eu pedir.
```
