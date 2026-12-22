# T00 — Bootstrap do pacote, bundle e assinatura

**Depende de:** — · **RFs:** — · **Specs:** [02-architecture.md](../specs/02-architecture.md) (Módulos, Bundle e assinatura), [ADR-0001](../adr/0001-swift-nativo-swiftpm.md)

## Objetivo
Criar o esqueleto compilável do projeto: pacote SwiftPM com os cinco targets, um app mínimo de barra de menus, o script que monta e assina o `.app` e a verificação do framework de testes.

## Arquivos
- `Package.swift`: `platforms: [.macOS(.v14)]`, Swift 6. Targets: `AgentCore`, `AnthropicClient`, `MacPlatform`, `VoiceInput` (libraries), `AeroPilotApp` (executable), `AgentCoreTests`, `AnthropicClientTests`, `MacPlatformTests`. Dependências entre targets conforme a spec 02.
- `Sources/<Target>/<Target>.swift`: placeholder mínimo por target (ex.: `public enum AgentCoreVersion { public static let value = "0.1.0" }`).
- `Sources/AeroPilotApp/AeroPilotApp.swift`: `@main struct AeroPilotApp: App` com `MenuBarExtra("AeroPilot", systemImage: "airplane")` e um item "Sair".
- `Resources/Info.plist` (chaves da spec 02), `Resources/AeroPilot.entitlements` (sem sandbox; `com.apple.security.device.audio-input`).
- `scripts/bundle.sh` (executável, `set -euo pipefail`): `--debug|--release`; monta `build/AeroPilot.app`; copia os bundles de recursos do SwiftPM; assina com `$AEROPILOT_SIGN_IDENTITY` (padrão "AeroPilot Dev"), com fallback ad-hoc e aviso.
- `.gitignore`: `.build/`, `build/`, `*.xcodeproj`, `.DS_Store`, `.swiftpm/`.
- `docs/dev-setup.md`: como criar o certificado autoassinado "AeroPilot Dev", resetar o TCC (`tccutil reset …`) e rodar o app.
- `Tests/AgentCoreTests/SmokeTests.swift`: um teste trivial.

## Especificação
- Verifique se `import Testing` funciona com `swift test` nas Command Line Tools. Se não funcionar, use XCTest em todos os targets de teste e registre a decisão no CHANGELOG e no `CLAUDE.md`.
- O executável **não** deve abrir janela no início (`LSUIElement = true`).
- Não adicione nenhuma dependência externa.

## Critérios de aceite
- [ ] `swift build` e `swift test` passam em um clone limpo.
- [ ] `scripts/bundle.sh` gera `build/AeroPilot.app`; `codesign -dv build/AeroPilot.app` mostra a identidade usada.
- [ ] `open build/AeroPilot.app` mostra o ícone na barra de menus, sem ícone no Dock; "Sair" encerra o app.
- [ ] Sem a identidade "AeroPilot Dev", o script assina ad-hoc e imprime o aviso sobre o TCC.
- [ ] `docs/dev-setup.md` existe e está correto.

## Testes
- `SmokeTests` (1 teste) roda em `swift test`.

## Fora do escopo
Qualquer funcionalidade além do item "Sair".
