# T15 — UI: barra de menus e painel

**Depende de:** T06, T13 · **RFs:** RF01, RF10 (ícone) · **Specs:** [01-product.md](../specs/01-product.md) (J2, Estados visuais, Textos de UI), [02-architecture.md](../specs/02-architecture.md#composição-aeropilotapp) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Dar ao usuário a entrada por texto, a linha do tempo, o botão Parar e o ícone por estado, ligados ao `AgentLoop`.

## Arquivos
- `Sources/AeroPilotApp/AppEnvironment.swift`: composição de todas as dependências (atuador real ou `DryRunActuator` conforme os Settings e o onboarding).
- `Sources/AeroPilotApp/MenuBar/*.swift`: `MenuBarExtra` com ícone por estado, "Novo pedido", "Ajustes…", "Sair".
- `Sources/AeroPilotApp/Panel/CommandPanel.swift`: `NSPanel` flutuante (`.nonactivatingPanel`, `level = .floating`), com campo de texto, linha do tempo (só `AgentEvent.progress` de blocos `text`, ações e decisões), botões Parar e "Nova conversa", rodapé com passos, duração e tokens, e faixa de dry-run.
- `Sources/AeroPilotApp/Panel/PanelViewModel.swift` (`@MainActor`): observa `AgentLoop.events`.
- `Sources/AeroPilotApp/Localizable.xcstrings` (ou `.strings`): textos da spec 01.

## Especificação
- O painel implementa `OwnUIControlling.placePanel(avoiding:)` (canto oposto ao alvo) e `ownMouseAcceptingWindow(at:)`.
- Enviar uma nova instrução, "Nova conversa" ou abrir Ajustes com um cartão aberto **nega** o cartão (essas interações também são intervenções C6, detectadas em T14).
- A linha do tempo pode truncar `type` para caber; o cartão (T16) nunca trunca.

## Critérios de aceite
- [ ] Tarefa por texto completa em dry-run (E2E 11).
- [ ] Ícone e faixa mudam conforme a tabela de estados.
- [ ] Nenhum conteúdo de thinking aparece na UI.
- [ ] VoiceOver lê o campo, os botões e os itens da linha do tempo.

## Testes
- `PanelViewModelTests` (pode ficar em um target de teste do app ou num módulo `AppUI` testável): mapeamento de `AgentEvent` → itens da linha do tempo; truncamento só na linha do tempo; enviar com cartão aberto → chama a negação.

## Complemento: uso no painel ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- Rodapé do painel: modelo ativo + `usage.task` (tokens e custo estimado da tarefa), atualizado a cada `AgentEvent.usage`; `usage.unknown` quando aplicável.
- Resumo final inclui tokens por categoria, custo estimado e `usage.disclaimer`.

- [ ] Em dry-run com `FakeLLM`, o rodapé mostra os valores esperados.

## Fora do escopo
O cartão (T16), hotkeys (T17), onboarding e Ajustes (T18).
