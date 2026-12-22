# T25 — Adaptador local experimental (condicional ao T24)

**Depende de:** T24 com recomendação favorável e aprovação do usuário · **RFs:** RF17 · **Specs:** [11-providers-models-cost.md](../specs/11-providers-models-cost.md) §2.4 e §7, [07-safety-privacy.md](../specs/07-safety-privacy.md)

> Nunca padrão; rotulado "experimental" na UI. Se o runtime local exigir dependência externa embutida, escreva antes um ADR. A opção preferida é falar com um servidor local já instalado pelo usuário (ex.: `llama-server` em `127.0.0.1`) por HTTP, sem embutir nada.

## Objetivo
Oferecer `provider = local` para quem prioriza que as capturas não saiam do Mac, aceitando latência e qualidade menores.

## Especificação
- `LocalModelClient` (novo target): prompt e parser próprios que produzem `TurnItem`s; qualquer saída fora do formato → `.unsupported` (nunca uma "melhor aproximação").
- Só `127.0.0.1`; sem credenciais; timeout por passo configurável (padrão derivado do T24).
- Todas as garantias da spec 07 permanecem; o custo aparece como "sem custo de API" (`.usd(0)` explícito só para provedor local, com nota sobre energia e tempo).
- Variante restrita, se o T24 indicar: usar o modelo local só como localizador de elementos para melhorar o **alvo exibido no cartão**, nunca para decidir ações.

## Critérios de aceite
- [ ] Cenários S1–S17 passam com `FakeLLM` no formato local.
- [ ] E2E 1–4 em dry-run registrados com latência por passo.
- [ ] A UI mostra o aviso "experimental" e a latência média por passo.

## Testes
Parser com fixtures de saídas válidas, malformadas e ambíguas.

## Fora do escopo
Treinar ou ajustar modelos; embutir pesos no app.
