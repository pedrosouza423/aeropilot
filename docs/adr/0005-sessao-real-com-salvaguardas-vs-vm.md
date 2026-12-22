# ADR-0005 — Rodar na sessão real do usuário, com salvaguardas, em vez de VM

- **Status:** aceito
- **Data:** 2026-12-22
- **Relacionados:** [07-safety-privacy.md](../specs/07-safety-privacy.md), ADR-0003, T17

## Contexto
A documentação de computer use da Anthropic recomenda rodar o agente num ambiente isolado (VM ou container com privilégios mínimos), longe de credenciais e dados sensíveis. A proposta do AeroPilot, porém, é ajudar o usuário **no próprio Mac**, com os apps e arquivos dele.

## Decisão
- O AeroPilot roda na **sessão real** do usuário, assumindo o risco de forma explícita e mitigando-o com:
  - revisão humana de **toda ação mutante** por padrão, uma por vez, com revalidação e falha fechada (ADR-0003);
  - kill switch (< 200 ms), pausa por intervenção física, overlay visível e limites de passos, tempo e tokens;
  - apps bloqueados nunca capturados nem acionados; detecção de campo seguro (sem tratá-la como garantia);
  - **dry-run forçado** até o onboarding ser concluído; consentimento que explica os riscos e as limitações;
  - recomendação, no onboarding e no README, de usar um **usuário macOS separado ou uma VM** durante testes e desenvolvimento.
- Execução em VM ou display virtual fica no roadmap (Fase 2 para o harness de avaliação; Fase 3 como modo de produto).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Rodar só em VM (Tart/UTM) | Seguro, mas não atende à proposta; fica para testes e avaliação |
| Usuário macOS dedicado obrigatório | Atrito alto para o protótipo; vira recomendação |
| Display virtual / segundo plano | Complexo (APIs privadas ou limitadas); Fase 3 |

## Consequências
- (+) Utilidade real: o agente opera os apps do usuário.
- (−) O risco residual existe e não é eliminado pelas salvaguardas; ele é comunicado ao usuário.
- (−) Os testes E2E alteram o ambiente real; usar `~/AeroPilotSandbox` e um usuário de teste.
