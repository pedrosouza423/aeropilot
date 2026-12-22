# T11 — ConfirmationComposer, ApprovalValidator e UserInputClassifier

**Depende de:** T01, T03, T10 · **RFs:** RF07 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md) (Confirmação por ação, Classificação de input, Sequência de confirmação e revalidação, Limitações), [04-interfaces.md](../specs/04-interfaces.md#confirmação-e-aprovação), [09-testing.md](../specs/09-testing.md#casos-do-classificador-userinputclassifiertests)

## Objetivo
Implementar, **puras e no `AgentCore`**, as três peças críticas da revisão por ação:
1. `ConfirmationComposer`: monta o cartão com a ação completa, o alvo, os efeitos (conhecidos, declarados ou desconhecidos) e os avisos de incerteza;
2. `ApprovalValidator`: compara S0×S1 e o token;
3. `UserInputClassifier`: isenta só o gesto de decisão comprovado e falha fechado.

## Arquivos
- `Sources/AgentCore/Confirmation/ConfirmationComposer.swift`
- `Sources/AgentCore/Confirmation/CanonicalAction.swift`: codificação **binária TLV v1** exatamente como em [04-interfaces.md §Codificação canônica](../specs/04-interfaces.md#codificação-canônica-da-ação-canonicalaction-v1): inequívoca para todos os parâmetros, sem normalização Unicode, `Double` por padrão de bits, opcionais com presença explícita. Comparação exata de bytes. **Sensível:** não é `Codable`, tem descrições redigidas, `wipe()` e nunca é logada ou persistida.
- `Sources/AgentCore/Confirmation/ApprovalValidator.swift`
- `Sources/AgentCore/Confirmation/UserInputClassifier.swift`

## Especificação
- **Composer:** regras da spec 04 §Confirmação e aprovação. `type` aparece com o **texto inteiro**; nada é formulado como certo; a nota do agente entra como `.declaredByAgent` e nunca vem de `thinking`; sem nota e sem efeito conhecido → `[.unknown]` + aviso de não declarado.
- **Validator:** todas as verificações da tabela S0×S1 da spec 07, com os limiares de `RevalidationThresholds` (limites inclusivos: distância == limite é válida). A primeira falha encontrada determina o motivo, mas o resultado registra todas (para o log). Token consumido → `tokenAlreadyUsed`.
- **Classifier:** tabela C1–C9 e critérios do gesto (par down/up local no Permitir habilitado do `cardID` com `eventNumber` conferido; hotkey `cardAllow` com `flagsChanged` de ⌘ atribuídos em até 1,5 s; AXPress no botão habilitado). Tudo que não se prova gesto → intervenção. Sem cartão ativo → nunca decide. `isAvailable == false` → nenhuma aprovação.

## Critérios de aceite
- [ ] Nenhum caminho produz `.decision(.allow)` sem um gesto comprovado completo (teste de propriedade K20).
- [ ] Toda verificação do validator tem teste positivo (no limite) e negativo (acima do limite).
- [ ] O composer nunca trunca `type` e nunca usa conteúdo de thinking.
- [ ] `CanonicalAction` inequívoca e redigida; nenhum tipo `Codable` ou `SessionEvent` a contém.

## Testes
- `ConfirmationComposerTests`, `ApprovalValidatorTests` e `UserInputClassifierTests` (K1–K20), conforme a spec 09.
- `CanonicalActionTests`: todos os casos da spec 09 (inequivocidade, igualdade exata, NFC × NFD, `0.0` × `-0.0`, opcionais, redação das descrições, `wipe`).

## Fora do escopo
A ponte AppKit dos eventos (T14) e a UI do cartão (T16).
