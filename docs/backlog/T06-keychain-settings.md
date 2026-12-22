# T06 — Keychain e Settings

**Depende de:** T01 · **RFs:** RF15 · **Specs:** [04-interfaces.md](../specs/04-interfaces.md#settings-persistidos-em-userdefaults-chave-settingsv1-json), [07-safety-privacy.md](../specs/07-safety-privacy.md#modos-de-confirmação) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Persistir a API key no Keychain e os ajustes em UserDefaults, com padrões conservadores.

## Arquivos
- `Sources/MacPlatform/KeychainStore.swift`: `save/read/delete` (serviço `dev.aeropilot.app`, conta `anthropic-api-key`, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`); implementa `APIKeyProviding`.
- `Sources/AgentCore/Settings.swift`: `AppSettings` Codable com todos os campos e padrões da spec 04 (**`confirmationMode = .all`**), migração por versão (`settings.v1`).
- `Sources/MacPlatform/SettingsStore.swift`: leitura e gravação em `UserDefaults` (suíte injetável para testes); `setConfirmationMode(_:acknowledgedWarning:)` **rejeita** a mudança para `.riskyOnly` se `acknowledgedWarning == false`; a volta para `.all` é sempre aceita.

## Critérios de aceite
- [ ] O padrão de fábrica é `.all`, `dryRun` é `true` até `onboardingCompleted`, e os limites são 50/600/200000.
- [ ] Mudar para `.riskyOnly` sem confirmação do aviso é impossível pela API do store.
- [ ] A key nunca aparece em `description`/`debugDescription` nem em logs (mostrar só `…abcd`).

## Testes
- `SettingsStoreTests` (UserDefaults de suíte temporária): padrões, ida e volta, migração de JSON sem campos novos, regra do aviso de modo.
- `KeychainStoreTests`: só com `AEROPILOT_KEYCHAIN_TEST=1` (o Keychain pode pedir senha); caso contrário, pulado.

## Complemento: modelo e custo ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
- Campos novos de Settings (spec 04): `provider` (`anthropic`), `model` (`claude-sonnet-5-5`), `modelProbes`, `cost.capPerTaskUSD` (2.00), `cost.monthlyAlertUSD` (null), `cost.prices` (tabela padrão).
- Migração: settings antigos com `model = claude-opus-5-5` **são mantidos** (é escolha do usuário); só ausência de valor usa o novo padrão.
- `UsageStore` (MacPlatform): totais por dia e mês em JSON, só contagens e estimativas; "Apagar histórico" também zera.

- [ ] Padrões novos lidos corretamente; migração preserva escolha anterior.
- [ ] `UsageStoreTests`: agregação por dia/mês com `TestClock`; virada de mês; apagar.

## Fora do escopo
A UI de Ajustes (T18).
