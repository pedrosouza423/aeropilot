# aeropilot
Protótipo de agente de IA para controle do computador, inspirado no Skydive.

O AeroPilot é um app de barra de menus para macOS: você pede algo por texto ou voz e um agente (Claude) executa a tarefa vendo a tela e usando mouse e teclado. Você acompanha cada passo, aprova as ações de risco e pode parar a qualquer momento.

> **Status:** em especificação. Ainda não há código; as specs e o backlog do MVP estão em [`docs/`](docs/).

## Documentação
- [Visão geral, premissas e decisões](docs/specs/00-overview.md)
- [Produto e requisitos](docs/specs/01-product.md)
- [Arquitetura](docs/specs/02-architecture.md)
- [Segurança e privacidade](docs/specs/07-safety-privacy.md)
- [Backlog do MVP](docs/backlog/README.md)
- [Decisões de arquitetura (ADRs)](docs/adr/)
- [Guia para agentes de código](CLAUDE.md)
- [Como continuar (estado atual e próximos passos)](docs/CONTINUAR.md)

## Requisitos previstos
macOS 14 ou superior (alvo principal: um MacBook Pro 2019 Intel com macOS 26), Swift 6 (Command Line Tools) e uma conta da Anthropic com API key; o modelo padrão previsto é `claude-sonnet-5-5`, e o uso é cobrado pela API (o app mostra uma **estimativa** de custo). A avaliação de provedores, incluindo OpenAI, Codex e modelo local, está em [docs/specs/11-providers-models-cost.md](docs/specs/11-providers-models-cost.md). O app pede as permissões de Acessibilidade e Gravação de Tela; Microfone e Reconhecimento de Fala só são pedidos se você usar a voz.

## Aviso
O AeroPilot controla o seu Mac de verdade. Durante os testes, prefira um usuário macOS separado ou uma VM, e use o modo dry-run.
