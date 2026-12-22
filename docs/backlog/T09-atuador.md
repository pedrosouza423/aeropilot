# T09 — Atuador CGEvent + dry-run

**Depende de:** T02, T03, T07 · **RFs:** RF04, RF08, RF14 · **Specs:** [05-perception-actuation.md](../specs/05-perception-actuation.md#atuação-cgeventactuator)

## Objetivo
Executar as ações de mouse e teclado com segurança de cancelamento, e oferecer um atuador de dry-run.

## Arquivos
- `Sources/MacPlatform/CGEventActuator.swift` (actor): implementação de `InputActuating` conforme a spec 05; marca `0xAE60` em todo evento; flag atômica de cancelamento checada antes de **cada** evento; rastreamento de teclas e botões pressionados; `cancelAll()` solta tudo.
- `Sources/MacPlatform/EventFactory.swift`: montagem pura dos `CGEvent` (sem postar), testável.
- `Sources/AgentCore/DryRunActuator.swift`: registra as ações e mantém um cursor virtual.

## Critérios de aceite
- [ ] Manual (em `~/AeroPilotSandbox` com TextEdit): clique, duplo e triplo clique, botão direito, drag, scroll nas 4 direções, `type` com acentos e emoji ("ação ✓ 🚀"), `key` com combos, `hold_key`.
- [ ] `cancelAll()` durante um `type` de 2.000 caracteres para em < 200 ms, sem caracteres extras nem modificadores presos.
- [ ] Sem Acessibilidade → `ActuationError.permissionDenied`.

## Testes
- `EventFactoryTests`: tipo de evento, flags, `clickState`, campo `eventSourceUserData == 0xAE60`, divisão de `type` em blocos de até 20 unidades UTF-16 sem partir pares substitutos (sem postar nada).
- `DryRunActuatorTests`: registro das ações e `cursor_position` virtual.

## Fora do escopo
Política, confirmação e revalidação (T10–T12).
