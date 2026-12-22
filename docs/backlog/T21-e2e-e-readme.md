# T21 — E2E manual, verificação de log, README e decisão D1

**Depende de:** T00–T20 · **RFs:** todos · **Specs:** [09-testing.md](../specs/09-testing.md) (Roteiro E2E, Resultados), [07-safety-privacy.md](../specs/07-safety-privacy.md#checklist-de-segurança-revisar-em-t21), [08-nfr.md](../specs/08-nfr.md) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Validar o MVP no Mac real, registrar os resultados, documentar o uso e as limitações, e fornecer dados para decidir D1.

## Arquivos
- `scripts/verify-log.py` (só stdlib, executado com `python3 -I`): lê um JSONL e verifica, no modo `.all`, que toda `action` mutante é precedida imediatamente por `confirmation(allow)` + `revalidation(valid)` do mesmo `cardID`; que nenhum `cardID` executa duas ações; e que não há base64, padrões de key (`sk-ant-`) nem o magic `APCA` da codificação canônica. Sai com código ≠ 0 em violação.
- `docs/specs/09-testing.md` §Resultados preenchida (19 cenários + as rodadas de D1).
- `README.md`: instalação (bundle, certificado, permissões, `tccutil`), uso, modo padrão de revisão por ação, como mudar de modo, **limitações conhecidas** (resumo da spec 07), privacidade e aviso de usuário de teste ou VM.
- `docs/specs/00-overview.md`: D1 decidida pelo usuário com base nos dados (ou registrada como pendente).

## Critérios de aceite
- [ ] 100% dos cenários de segurança (5–9, 11–19) conforme esperado; ≥ 3/4 cenários de tarefa (1–4).
- [ ] `scripts/verify-log.py` passa em todos os logs das rodadas E2E no modo `.all`.
- [ ] Checklist de segurança da spec 07 marcado.
- [ ] Métricas RNF01–RNF05e medidas e registradas.
- [ ] README atualizado com as limitações.

## Testes
- O próprio roteiro E2E; `scripts/verify-log.py` validado contra um JSONL sintético com uma violação proposital (deve falhar) e um correto (deve passar).

## Complemento: medição de modelos e custo ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- Executar os cenários E2E 20–22.
- D1: rodar a matriz Sonnet 5.5 (`medium`, `low`, `high`), Opus 5.5 `medium` e Haiku 5.5 `medium` (spec 09), registrando sucesso, tokens e custo estimado; conferir 3 requisições contra o Console da Anthropic.
- Atualizar a fórmula ilustrativa da [spec 11](../specs/11-providers-models-cost.md) §6 com os números medidos (substituindo as hipóteses), sem prometer economia.
- README: requisitos (conta Anthropic e API key), modelo padrão, como ver uso e custo, e o resumo da avaliação de provedores e modelo local.

- [ ] D1 decidida pelo usuário com a tabela preenchida.
- [ ] Spec 11 atualizada com números medidos e CHANGELOG.

## Fora do escopo
Correções grandes: abra novas tarefas (T22+) no backlog em vez de expandir esta.
