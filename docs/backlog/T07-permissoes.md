# T07 — Serviço de permissões

**Depende de:** T00 · **RFs:** RF11 · **Specs:** [07-safety-privacy.md](../specs/07-safety-privacy.md#permissões-tcc)

## Objetivo
Consultar e solicitar as permissões de Acessibilidade, Gravação de Tela, Microfone e Reconhecimento de Fala, e abrir os painéis certos dos Ajustes do Sistema.

## Arquivos
- `Sources/MacPlatform/PermissionsService.swift`: `status(for:) -> PermissionStatus` (`.granted/.denied/.notDetermined/.requiresRestart`), `request(_:)`, `openSettings(for:)`, publicando mudanças (polling de 1 s só enquanto o onboarding ou o painel de permissões estiver aberto).
- Um protocolo `PermissionsProviding` no `AgentCore` (ou no próprio `MacPlatform`) para permitir fakes na UI.

## Especificação
- APIs da spec 07. Gravação de Tela concedida durante a execução → estado `.requiresRestart` até reiniciar.
- Microfone e Fala só são solicitados quando a voz é usada pela primeira vez.

## Critérios de aceite (manuais, registrar o resultado no próprio arquivo)
- [ ] Status corretos para as 4 permissões em uma conta sem concessões e depois de conceder cada uma.
- [ ] Os deep links abrem o painel certo dos Ajustes do Sistema no macOS 14+ (testado no macOS 26).
- [ ] Sem polling quando nenhuma UI de permissões está aberta.

## Testes
- `PermissionStateTests` para a lógica de agregação ("pronto" exige Acessibilidade e Gravação concedidas, sem `requiresRestart`).

## Fora do escopo
A UI do onboarding (T18).
