# Ambiente de desenvolvimento

Pré-requisitos: macOS 14+, Swift 6.x das Command Line Tools (sem Xcode). Nada além de frameworks da Apple.

## Compilar, testar e rodar
```sh
swift build
swift test
scripts/bundle.sh [--debug|--release]   # gera build/AeroPilot.app
open build/AeroPilot.app                # ícone de avião na barra de menus; "Sair" encerra
```
O app tem `LSUIElement = true`: não aparece no Dock nem abre janela.

## Testes nas Command Line Tools
Verificado em 2026-12-22 (Swift 6.3.3, CLT, macOS 26.7.3 Intel):
- `import XCTest` **não** compila (as CLT não trazem o XCTest).
- `import Testing` só compila porque `Package.swift` aponta os alvos de teste para
  `/Library/Developer/CommandLineTools/Library/Developer/Frameworks` (flags `-F` e `-rpath`).
- Situação do runner: ver o CHANGELOG (entrada F0.1). Não presuma que `swift test` executa os testes só porque o build termina.

## Certificado de assinatura "AeroPilot Dev" (passo manual)
Sem ele, `scripts/bundle.sh` assina ad-hoc e as permissões TCC precisam ser reconcedidas a cada build.
1. Abra **Acesso às Chaves** → menu **Acesso às Chaves → Assistente de Certificado → Criar um Certificado…**
2. Nome: `AeroPilot Dev`; Tipo de identidade: **Raiz autoassinada**; Tipo de certificado: **Assinatura de Código**. Crie.
3. Confira: `security find-identity -v -p codesigning` deve listar `"AeroPilot Dev"`.
4. Para usar outra identidade: `AEROPILOT_SIGN_IDENTITY="Nome" scripts/bundle.sh`.

## Resetar permissões (TCC)
```sh
tccutil reset Accessibility dev.aeropilot.app
tccutil reset ScreenCapture dev.aeropilot.app
tccutil reset Microphone dev.aeropilot.app
tccutil reset SpeechRecognition dev.aeropilot.app
```
Depois reabra o app e conceda de novo em Ajustes do Sistema → Privacidade e Segurança.
