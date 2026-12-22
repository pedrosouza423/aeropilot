# T16 — UI do cartão de confirmação e de perguntas

**Depende de:** T11, T14, T15 · **RFs:** RF07 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md) (Conteúdo do cartão, Decisão, Comportamento do cartão para não perturbar o alvo, Classificação de input), [01-product.md](../specs/01-product.md) (J4, J6, Textos)

> **Após a F0:** o balão de confirmação da [F0](F0-fatia-fina.md#balões) já existe; esta tarefa o completa como o cartão da spec 07 (miniatura, revalidação, classificador de gestos), mantendo o formato de balão ancorado no alvo.

## Objetivo
Apresentar **uma ação por cartão** com ação, alvo, miniatura, efeito ou incerteza e risco, sem roubar o foco nem cobrir o alvo, e devolver só decisões comprovadas.

## Arquivos
- `Sources/AeroPilotApp/Confirmation/ConfirmationCardView.swift`: seções Ação (texto de `type` completo, rolável, com espaços e quebras visíveis), Alvo (+ miniatura com marcador), Efeito pretendido ("Segundo o agente (não verificado): …", efeito conhecido, ou "Efeito não verificável"), Avisos, Risco, contador de timeout; botões Permitir (ativo após 1 s) e Negar.
- `Sources/AeroPilotApp/Confirmation/ConfirmationCoordinator.swift` (`@MainActor`): implementa `UserInteracting.confirm/ask`; registra os hotkeys temporários `cardAllow` (⌘↩) e `cardDeny` (Esc) só enquanto o cartão está visível; repassa ao `InterventionMonitor` o `eventNumber` do clique que acionou o botão e as AXPress; timeout (60 s) → `.timeout`; fechar, parar, nova instrução ou Ajustes → `.deny`; implementa `dismissCard`.
- `Sources/AeroPilotApp/Confirmation/AskView.swift`: perguntas (`clarification` com campo de resposta; `confirmation` com Permitir/Negar), timeout de 120 s.

## Especificação
- Painel **não ativador** e **nunca janela-chave** durante o cartão (`canBecomeKey == false`, botões com `acceptsFirstMouse`), para o foco do app alvo ficar intacto.
- Sem `isAvailable` do monitor → cartão com o aviso `confirm.monitorUnavailable` e Permitir desabilitado.
- Enter sozinho nunca permite.

## Critérios de aceite
- [ ] E2E 7, 13, 14, 15, 16 e 17 conforme a spec 09.
- [ ] Durante o cartão, o cursor de texto do app alvo continua no mesmo campo (verificado no TextEdit).
- [ ] O cartão nunca se sobrepõe à região de 96×96 pt do alvo.

## Testes
- `ConfirmationCoordinatorTests` (com `FakeInterventionMonitor` e `TestClock`): timeout → `.timeout`; Permitir antes de 1 s ignorado; nova instrução com cartão aberto → `.deny`; decisão só retorna `.allow` se `verifiedDecision` confirmar; hotkeys temporários registrados e removidos.

## Fora do escopo
A lógica do classificador e do validator (T11).
