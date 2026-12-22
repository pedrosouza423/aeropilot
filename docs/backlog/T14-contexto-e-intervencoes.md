# T14 — ContextProvider (snapshots) e InterventionMonitor

**Depende de:** T03, T07, T08, T11 · **RFs:** RF06, RF07, RF09 · **Specs:** [05-perception-actuation.md](../specs/05-perception-actuation.md#contextprovider), [07-safety-privacy.md](../specs/07-safety-privacy.md) (Classificação de input, Sequência de confirmação e revalidação)

## Objetivo
Implementar no `MacPlatform` os adaptadores que observam o sistema: o `ContextProvider` (que monta o `TargetSnapshot`) e o `InterventionMonitor` (que traduz eventos AppKit e Carbon em `UserInputEvent` e delega ao `UserInputClassifier`).

## Arquivos
- `Sources/MacPlatform/ContextProvider.swift`: app em primeiro plano (bundle, nome, pid); janela sob o ponto (`CGWindowListCopyWindowInfo`, ignorando janelas do AeroPilot); elemento AX sob o ponto (`AXUIElementCopyElementAtPosition`: role, subrole, label = `AXTitle`/`AXDescription`/`AXValue` resumido, frame); **foco do app alvo** (`AXUIElementCreateApplication(pid)` → `kAXFocusedUIElementAttribute`), com `focusedElementIsSecure` (`nil` se o AX falhar); hashes via `LocalCapture` (T08); contador vindo do monitor. Timeout AX de 0,25 s.
- `Sources/MacPlatform/InterventionMonitor.swift`: monitores global e local (`leftMouseDown/Up`, `rightMouseDown/Up`, `otherMouseDown/Up`, `keyDown/Up`, `flagsChanged`, `scrollWheel`, `leftMouseDragged`, `mouseMoved`), registro dos hotkeys e das AXPress encaminhadas pelo cartão; tradução para `UserInputEvent` (janela → `WindowRole`, view → `ControlRole`, `eventNumber`, sintético por `eventSourceUserData`); contador; `beginCard`/`endCard`/`verifiedDecision`; `isAvailable` = monitores instalados com sucesso. Também alimenta o takeover em `running`.

## Especificação
- Toda lógica de decisão fica no `UserInputClassifier` (T11); este arquivo só traduz.
- Um evento que não se consegue traduzir com segurança vira `windowRole: .unknown` (falha fechado).
- Os snapshots S0 e S1 usam exatamente o mesmo método (mesmo filtro, sem cursor).

## Critérios de aceite (manuais, com log de depuração)
- [ ] Clicar em Permitir num cartão de teste gera `decision(.allow)` sem incrementar o contador.
- [ ] Clicar em outro app com o cartão aberto incrementa o contador (C5).
- [ ] Clicar no campo do painel com o cartão aberto incrementa o contador (C6).
- [ ] ⌘↩ com o cartão aberto → decisão; ⌥ solto → intervenção.
- [ ] O elemento AX e a janela sob o ponto aparecem corretos no Safari, no TextEdit e no Finder; num app sem AX, o elemento é `nil`.
- [ ] Hashes estáveis (distância ≤ 2) para duas capturas seguidas de uma tela parada.

## Testes
- `EventTranslationTests` (MacPlatformTests): tradução de `NSEvent` construídos em memória (`NSEvent.mouseEvent(...)`/`keyEvent(...)`, sem postar) para `UserInputEvent`.
- O restante é coberto pelos testes puros do T11 e pelo E2E.

## Fora do escopo
A UI do cartão (T16).
