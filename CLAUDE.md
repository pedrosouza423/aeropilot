# CLAUDE.md — Guia de execução do AeroPilot

Este repositório é implementado **tarefa por tarefa** a partir de specs versionadas. Leia isto antes de qualquer mudança.

## O que é
AeroPilot é um protótipo de app nativo para macOS (barra de menus) em que um agente de IA (Claude, via Messages API + `computer_toolset_20260801`) executa pedidos do usuário vendo a tela e controlando mouse e teclado, com confirmação de ações de risco, kill switch e privacidade por padrão.

## Ordem de leitura
1. [docs/specs/00-overview.md](docs/specs/00-overview.md): premissas, decisões e mapa das specs.
   - Para provedor, modelo, uso e custo: [docs/specs/11-providers-models-cost.md](docs/specs/11-providers-models-cost.md) e [ADR-0006](docs/adr/0006-provedores-modelos-e-custo.md).
2. [docs/backlog/README.md](docs/backlog/README.md): ordem das tarefas, dependências e Definition of Done.
3. O arquivo da tarefa atual (`docs/backlog/Txx-*.md`) e **somente** as seções de spec que ele cita.

## Regras de trabalho
- **Uma tarefa por vez**, na ordem do backlog, respeitando as dependências. Não adiante trabalho de tarefas futuras.
- A spec é a fonte da verdade. Se precisar divergir, atualize a spec no mesmo commit e registre a mudança em [docs/specs/CHANGELOG.md](docs/specs/CHANGELOG.md).
- Decisões em aberto (D1–D7 em `00-overview.md`) não se resolvem em silêncio: use o padrão provisório e registre-o.
- **Sem dependências externas** (pacotes SwiftPM, Homebrew) sem um ADR novo em `docs/adr/`. O MVP usa apenas frameworks da Apple.
- **Testes automatizados nunca postam eventos reais de mouse/teclado nem capturam a tela.** Use os fakes (`FakeLLM`, `FakeScreen`, `RecordingActuator`) e o `DryRunActuator`.
- Testes que chamam a API real só rodam com `AEROPILOT_LIVE_TEST=1` e ficam desabilitados por padrão.
- Nunca registre, imprima ou faça commit de API keys. A chave vive só no Keychain.
- Faça um commit por tarefa, com mensagem `Txx: <resumo>`, e só quando o usuário pedir ou autorizar.
- Antes de codificar contra a API da Anthropic, confira os detalhes do computer toolset na doc viva: https://platform.claude.com/docs/en/agents-and-tools/tool-use/computer-use-tool.md

## Comandos
```sh
swift build                       # compila todos os targets
scripts/test.sh                   # testes (use este, não `swift test` puro: nas CLT o puro sai com 0 SEM rodar testes; ver docs/dev-setup.md)
scripts/bundle.sh                 # gera build/AeroPilot.app assinado (ver T00)
open build/AeroPilot.app          # executa o app (permissões TCC exigem o .app, não o binário solto)
```
O ambiente tem **apenas Command Line Tools** (sem Xcode). Não crie `.xcodeproj`.

## Convenções Swift
- Swift 6 com strict concurrency. Use `actor`/`@MainActor` explicitamente; nada de `@unchecked Sendable` sem comentário que justifique.
- `AgentCore` importa apenas `Foundation`, nunca AppKit, SwiftUI ou CoreGraphics.
- Nada de `try!`, `fatalError` ou force unwrap fora de testes.
- Erros de domínio tipados (`enum ...Error: Error`) com mensagens em pt-BR para a UI.
- Testes com `swift-testing` (`import Testing`); verificado no T00/F0.1: as CLT oferecem `Testing` (não `XCTest`), rodando via `scripts/test.sh`. Sempre confira no output a linha "Test run with N tests … passed".
- Strings de UI em `Localizable` (pt-BR padrão).

## Mapa do código (alvo)
```
Sources/AgentCore        domínio, loop, máquina de estados, política, dispatcher, mapeamento
Sources/AnthropicClient  wire types + cliente HTTP + adaptador neutro (ProviderAdapter) + catálogo de modelos
Sources/MacPlatform      captura, atuação, permissões, atalhos, takeover, AX, Keychain, logs
Sources/VoiceInput       reconhecimento de fala on-device
Sources/AeroPilotApp     UI (SwiftUI/AppKit) e composição
Tests/                   AgentCoreTests, AnthropicClientTests, Fixtures
```
