# T18 — Onboarding, consentimento e Ajustes

**Depende de:** T06, T07, T15 · **RFs:** RF11, RF15, RF16 · **Specs:** [01-product.md](../specs/01-product.md) (J1, Textos), [07-safety-privacy.md](../specs/07-safety-privacy.md) (Modos de confirmação, Limitações conhecidas, Privacidade), [ADR-0005](../adr/0005-sessao-real-com-salvaguardas-vs-vm.md) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Levar o usuário do primeiro uso até "Pronto", com consentimento informado e as limitações visíveis, e oferecer os Ajustes com o padrão conservador.

## Arquivos
- `Sources/AeroPilotApp/Onboarding/*.swift`: Boas-vindas; Consentimento (o que vai para a Anthropic; riscos do Mac real; recomendação de usuário de teste ou VM; **revisão de cada ação por padrão**; resumo das limitações: efeito de cliques e textos não previsível, listas e detecção de senha não são garantia, intenção do agente não verificada); API key + "Testar conexão"; permissões ao vivo; reinício quando necessário; "Pronto".
- `Sources/AeroPilotApp/Settings/*.swift`: modelo, effort, **modo de confirmação** (mudar para "só ações de risco" abre o aviso `settings.mode.warning` com checkbox obrigatório; voltar para "toda ação" é imediato), listas de apps (somente leitura no MVP, com "Editar JSON…"), atalhos, voz, log (retenção, "Apagar histórico"), dry-run, debug.

## Especificação
- Dry-run forçado até o onboarding terminar, ou enquanto o `InterventionMonitor` estiver indisponível.
- A mudança de modo é registrada no log (`settings_changed`).

## Critérios de aceite
- [ ] Primeiro uso do zero até "Pronto" (manual).
- [ ] E2E 12 (key inválida) e E2E 18 (mudança de modo com aviso).
- [ ] Os textos de consentimento e limitações batem com a spec 07.

## Testes
- `OnboardingFlowTests` (view model): sequência de etapas; não avança sem consentimento; não avança sem as permissões obrigatórias; dry-run forçado.
- `SettingsViewModelTests`: mudar para `.riskyOnly` sem checkbox é impossível.

## Complemento: modelo e uso nos Ajustes ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
Especificação: [spec 11](../specs/11-providers-models-cost.md) §5–§6; RF17–RF18.
- Ajustes → **Modelo:** provedor (só Anthropic no MVP; OpenAI/local aparecem desabilitados com "não disponível nesta versão"), lista via `ModelCatalog.listModels()`, effort, botão "Testar modelo" com `model.test.cost` antes; só modelos `compatible` selecionáveis (o padrão `claude-sonnet-5-5` também precisa passar no teste na primeira configuração ou no teste de conexão do onboarding).
- Ajustes → **Uso:** totais de hoje e do mês (`UsageStore`), tabela de preços (data, URL, edição), teto por tarefa, alerta mensal, `usage.pricesStale`.
- Onboarding: o "teste de conexão" passa a ser o probe do modelo padrão, com custo estimado mostrado antes.

- [ ] Cenário E2E 20 executado manualmente.
- [ ] Editar preço muda a estimativa das tarefas seguintes (não reescreve as anteriores).

## Fora do escopo
Edição das listas por UI (Fase 2).
