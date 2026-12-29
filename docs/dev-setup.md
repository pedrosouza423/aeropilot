# Ambiente de desenvolvimento

Pré-requisitos: macOS 14+, Swift 6.x das Command Line Tools (sem Xcode). Nada além de frameworks da Apple.

## Compilar, testar e rodar
```sh
swift build
scripts/test.sh                         # use este no lugar de `swift test`
scripts/bundle.sh [--debug|--release]   # gera build/AeroPilot.app
open build/AeroPilot.app                # ícone de avião na barra de menus; "Sair" encerra
```
O app tem `LSUIElement = true`: não aparece no Dock nem abre janela.

## Testes nas Command Line Tools
Verificado em 2026-12-22 (Swift 6.3.3, CLT, macOS 26.7.3 Intel):
- `import XCTest` **não** compila (as CLT não trazem o XCTest). Usamos `swift-testing`.
- O `Testing.framework` está em `/Library/Developer/CommandLineTools/Library/Developer/Frameworks`, fora do caminho padrão.
- **`swift test` puro sai com código 0 sem executar nenhum teste.** Causa: o `runner.swift` gerado pelo SwiftPM é compilado sem `-F`, então `#if canImport(Testing)` é falso e o `main` do runner não chama o entry point.
- **Use `scripts/test.sh`**, que passa `-Xswiftc -F`, `-Xlinker -F` e os `-rpath` necessários. Confira sempre a linha `Test run with N tests in … passed` na saída: sem ela, nada rodou.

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

## Verificação manual da F0.4 (permissões, captura, atuador)
Os testes automatizados não tocam o sistema real; estes passos sim, e são seus.
```sh
scripts/bundle.sh
open --env AEROPILOT_DEBUG_SAVE_SCREENSHOT=1 --env AEROPILOT_REAL_INPUT_TEST=1 build/AeroPilot.app
```
- `AEROPILOT_DEBUG_SAVE_SCREENSHOT=1`: o botão "Capturar em 5 s" grava a captura em `~/AeroPilotSandbox/ultima-captura.jpg` (só para você inspecionar; sem a variável nada vai ao disco).
- `AEROPILOT_REAL_INPUT_TEST=1`: mostra "Teste REAL do atuador", que **move o cursor de verdade** (exige Acessibilidade). Sem a variável o botão não existe.
- O AeroPilot em primeiro plano é um app bloqueado (spec 07); por isso a captura de teste espera 5 s para você trocar de app.
