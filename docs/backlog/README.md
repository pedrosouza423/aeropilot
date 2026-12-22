# Backlog do MVP (T00–T21) e tarefas condicionais (T22–T25)

Execute **uma tarefa por vez**, em ordem, respeitando as dependências. Cada arquivo `Txx-*.md` traz objetivo, requisitos cobertos, dependências, specs a ler, arquivos, especificação, critérios de aceite, testes e o que fica fora do escopo.

## Marco F0: fatia fina (comece por aqui)
Antes do T01, execute a [F0 — Fatia fina](F0-fatia-fina.md): um protótipo conversacional executável neste Mac (push-to-talk, balões na tela, ação confirmada a cada passo), em 6 PRs (F0.1–F0.6). A F0 inclui o T00 inteiro e adianta partes de outras tarefas; depois dela, siga a tabela abaixo a partir do T01, ampliando o código existente. Limitações temporárias da F0 estão no arquivo dela.

## Ordem e dependências
| ID | Tarefa | Depende de | RFs |
|---|---|---|---|
| [T00](T00-bootstrap.md) | Bootstrap do pacote, bundle e assinatura | — | — |
| [T01](T01-tipos-de-dominio.md) | Tipos de domínio, ports e tipos neutros de provedor/uso | T00 | base, RF17, RF18 |
| [T02](T02-keyspec.md) | Parser KeySpec e tabela de teclas | T01 | RF04 |
| [T03](T03-imagem-coordenadas-hash.md) | ImageSizing, CoordinateMapper e PerceptualHash | T01 | RF03, RF07 |
| [T04](T04-wire-types.md) | Wire types da Messages API (+ `usage`, Models API) + fixtures golden | T01 | RF04, RF05, RF18 |
| [T05](T05-cliente-http.md) | Cliente HTTP, adaptador neutro e catálogo/teste de modelo Anthropic | T04 | RF17 |
| [T06](T06-keychain-settings.md) | Keychain, Settings (modelo, custo) e UsageStore | T01 | RF15, RF17, RF18 |
| [T07](T07-permissoes.md) | Serviço de permissões | T00 | RF11 |
| [T08](T08-captura-de-tela.md) | Captura de tela (modelo + capturas locais) | T03, T07 | RF03 |
| [T09](T09-atuador.md) | Atuador CGEvent + dry-run | T02, T03, T07 | RF04, RF08, RF14 |
| [T10](T10-policy-engine.md) | PolicyEngine | T01, T02 | RF06 |
| [T11](T11-confirmacao-revalidacao-classificador.md) | ConfirmationComposer, ApprovalValidator e UserInputClassifier | T01, T03, T10 | RF07 |
| [T12](T12-tool-dispatcher.md) | ToolDispatcher (confirmação por ação + revalidação) | T04, T10, T11 | RF04–RF07 |
| [T13](T13-agent-loop-e-prompt.md) | AgentLoop, máquina de estados, system prompt, UsageMeter e teto de custo | T05, T12 | RF08, RF09, RF12, RF18 |
| [T14](T14-contexto-e-intervencoes.md) | ContextProvider (snapshots) e InterventionMonitor | T03, T07, T08, T11 | RF06, RF07, RF09 |
| [T15](T15-ui-painel.md) | UI: barra de menus e painel (com uso da tarefa) | T06, T13 | RF01, RF10, RF18 |
| [T16](T16-ui-confirmacao.md) | UI do cartão de confirmação e de perguntas | T11, T14, T15 | RF07 |
| [T17](T17-hotkeys-takeover.md) | Hotkeys, kill switch e takeover | T09, T14, T15 | RF08, RF09 |
| [T18](T18-onboarding-ajustes.md) | Onboarding, consentimento e Ajustes (modelo, uso e custo) | T06, T07, T15 | RF11, RF15–RF18 |
| [T19](T19-overlay-e-log.md) | Overlay de controle, log de sessão, métricas e custo no log | T08, T13, T15 | RF10, RF13, RF18 |
| [T20](T20-voz.md) | Voz push-to-talk | T07, T15 | RF02 |
| [T21](T21-e2e-e-readme.md) | E2E manual, verificação de log, README, decisão D1 (modelos e custo medidos) | T00–T20 | todos |

### Tarefas condicionais pós-MVP (não fazem parte do MVP)
Só comece com autorização explícita do usuário; cada uma pode ser arquivada pelo resultado da anterior. Avaliação de origem: [spec 11](../specs/11-providers-models-cost.md) e [ADR-0006](../adr/0006-provedores-modelos-e-custo.md).

| ID | Tarefa | Depende de | Condição |
|---|---|---|---|
| [T22](T22-spike-openai-computer.md) | Spike OpenAI Responses `computer` | T21 | Usuário autoriza chamadas pagas à OpenAI |
| [T23](T23-adaptador-openai.md) | Adaptador OpenAI | T22 | Relatório do T22 recomenda + usuário aprova |
| [T24](T24-benchmark-modelo-local.md) | Benchmark de modelo local neste Mac | T21 | Usuário aprova instalar ferramentas e baixar modelos |
| [T25](T25-adaptador-local-experimental.md) | Adaptador local experimental | T24 | Relatório do T24 recomenda + usuário aprova |

```mermaid
flowchart LR
  F0[F0 fatia fina<br/>inclui T00]-.->T01
  T00-->T01 & T07
  T01-->T02 & T03 & T04 & T06
  T01 & T02-->T10
  T04-->T05
  T03 & T07-->T08
  T02 & T03 & T07-->T09
  T01 & T03 & T10-->T11
  T04 & T10 & T11-->T12
  T05 & T12-->T13
  T03 & T07 & T08 & T11-->T14
  T06 & T13-->T15
  T11 & T14 & T15-->T16
  T09 & T14 & T15-->T17
  T06 & T07 & T15-->T18
  T08 & T13 & T15-->T19
  T07 & T15-->T20
  T16 & T17 & T18 & T19 & T20-->T21
  T21-.->T22-.->T23
  T21-.->T24-.->T25
```
Linhas tracejadas: tarefas condicionais pós-MVP.
Caminho crítico: T00 → T01 → T10 → T11 → T12 → T13 → T15 → T16 → T21. As tarefas T02–T09 e T14 podem ser intercaladas, desde que as dependências estejam prontas.

## Definition of Done (toda tarefa)
- [ ] `swift build` sem erros; sem warnings novos em `AgentCore` e `AnthropicClient`.
- [ ] `swift test` verde; os testes exigidos pela tarefa existem e passam.
- [ ] Critérios de aceite da tarefa marcados no próprio arquivo (troque `[ ]` por `[x]`).
- [ ] Nenhum teste automatizado posta eventos reais, captura a tela ou depende de permissões TCC.
- [ ] Sem segredos no código ou nos logs.
- [ ] Se a implementação divergiu da spec: spec atualizada + linha no [CHANGELOG](../specs/CHANGELOG.md).
- [ ] Decisões abertas usadas com o padrão provisório e registradas em [00-overview](../specs/00-overview.md#decisões-em-aberto).
- [ ] Um commit `Txx: <resumo>`, feito só quando o usuário autorizar.

## Matriz de rastreabilidade
| RF | Implementado em | Verificado por |
|---|---|---|
| RF01 texto | T15 | T15 aceite; E2E 1–4 |
| RF02 voz | T20 | `VoiceControllerTests`; E2E 10 |
| RF03 captura | T03, T08 | `ImageSizingTests`; T08 manual; E2E 19 |
| RF04 17 ações | T02, T04, T09, T12 | `ToolsetDecoderTests`, `KeySpecTests`, T09 manual |
| RF05 ferramentas próprias | T04, T12 | `ToolDispatcherTests`; S1–S2 |
| RF06 política (defesa em profundidade; padrão `.all`) | T10, T14 | `PolicyEngineTests`; S3a; E2E 13, 18 |
| RF07 confirmação por ação + revalidação + classificador | T11, T12, T16 | `ConfirmationComposerTests`, `ApprovalValidatorTests`, `UserInputClassifierTests` (K1–K20), S3b–S3n; E2E 7, 13–17 |
| RF08 kill switch | T09, T13, T17 | S5, S3g; E2E 5 |
| RF09 takeover | T13, T14, T17 | S9; E2E 6 |
| RF10 indicador | T15, T19 | E2E 1, 19 |
| RF11 onboarding | T07, T18 | E2E 12; T18 aceite |
| RF12 limites | T13 | S8 |
| RF13 log | T19 | `LogRedactionTests`; `scripts/verify-log.py` |
| RF14 dry-run | T09, T18 | E2E 11 |
| RF15 ajustes (modo com aviso) | T06, T18 | `SettingsStoreTests`; E2E 18 |
| RF16 limitações visíveis | T18, T21 | Revisão de texto; README |
| RF17 provedor e modelo | T01, T05, T06, T18 | `ModelCatalogTests`, `ProviderAdapterTests`, S16–S17; E2E 20 |
| RF18 uso e custo estimado | T01, T04, T06, T13, T15, T18, T19 | `UsageMeterTests`, `UsageStoreTests`, S14–S15; E2E 21–22 |
