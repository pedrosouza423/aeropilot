# ADR-0001 — App nativo em Swift, build com SwiftPM sem Xcode

- **Status:** aceito
- **Data:** 2026-12-22
- **Relacionados:** [02-architecture.md](../specs/02-architecture.md), T00

## Contexto
O AeroPilot precisa capturar a tela, postar eventos de mouse e teclado, ler a árvore de acessibilidade, registrar atalhos globais, reconhecer fala no dispositivo e viver na barra de menus do macOS. O ambiente de desenvolvimento tem só as **Command Line Tools** (Swift 6.3, sem Xcode) e a implementação será feita por um agente de código, que edita arquivos de texto com segurança, mas não um `.pbxproj`.

## Decisão
- App **nativo Swift 6** com **SwiftUI + AppKit**, mínimo **macOS 14** (exigido pelo `SCScreenshotManager`).
- Projeto em **Swift Package Manager**, com os targets `AgentCore`, `AnthropicClient`, `MacPlatform`, `VoiceInput` e `AeroPilotApp` (executável), mais os de teste.
- **`scripts/bundle.sh`** monta `build/AeroPilot.app` (Info.plist, recursos, entitlements) e assina com o certificado local "AeroPilot Dev" (fallback ad-hoc).
- Sem App Sandbox (ele impede CGEvent e AX). Só frameworks da Apple; qualquer dependência externa exige um ADR novo.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Python (pyobjc/pyautogui) + UI web | Prototipagem rápida, mas permissões TCC presas ao interpretador, UI de barra de menus frágil e empacotamento ruim |
| Electron/Tauri | Precisa de módulos nativos para AX/CGEvent/ScreenCaptureKit de qualquer forma; mais peso |
| Projeto Xcode | Xcode não está instalado; `.pbxproj` é difícil de editar com segurança por um agente |

## Consequências
- (+) Acesso de primeira classe às APIs do sistema; binário leve; testes com `swift test`.
- (+) `AgentCore` puro e testável sem permissões.
- (−) Sem Interface Builder nem previews do Xcode; a UI é feita só em código.
- (−) Permissões TCC dependem da assinatura: com ad-hoc, cada build exige reconceder (mitigado pelo certificado autoassinado, D6).
- (−) `swift-testing` com CLT precisa ser verificado em T00 (com fallback para XCTest).
