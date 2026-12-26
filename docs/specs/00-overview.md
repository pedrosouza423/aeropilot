# 00 — Visão geral, premissas e decisões

## Visão
O AeroPilot é um protótipo de **agente de IA que opera o Mac**. O usuário faz um pedido por texto ou voz; o agente observa a tela por capturas, decide as ações com o Claude e executa cliques, rolagens e digitação, até concluir a tarefa ou precisar do usuário.

O projeto se inspira só no **conceito** de assistentes que operam o computador (a referência citada no README é o "Skydive"). Nome, identidade visual, textos de UI, prompts e código são originais. Nenhum código, marca, ativo ou texto proprietário de terceiros deve ser copiado.

### Princípios
1. **O usuário está no comando:** o agente é sempre visível e interrompível e, **por padrão, cada ação mutante é revisada e aprovada individualmente**, imediatamente antes de executar.
2. **Aprovação vale para a ação e o estado revisados:** antes de executar, o alvo e o estado são revalidados; qualquer mudança ou intervenção invalida a aprovação e exige nova observação e nova confirmação. Na dúvida, falha fechado.
3. **Nenhuma camada automática é garantia:** a política determinística, as listas de apps, a detecção de campo seguro e o julgamento do modelo são defesa em profundidade; as limitações estão documentadas em [07-safety-privacy.md](07-safety-privacy.md#limitações-conhecidas).
4. **Privacidade por padrão:** capturas não são gravadas em disco; nada sai do Mac além das chamadas à API do Claude.
5. **MVP pequeno e executável:** tarefas curtas, um monitor, apenas frameworks da Apple.

## Glossário
| Termo | Significado |
|---|---|
| Tarefa | Um pedido do usuário e toda a execução até um estado final |
| Sessão | Uma conversa com o modelo (pode conter várias tarefas por continuação) |
| Passo | Uma chamada à API + execução do lote de ações retornado |
| Lote (batch) | Os vários `tool_use` que o modelo pode devolver numa única resposta |
| Toolset | `computer_toolset_20260801`, o conjunto de 17 ferramentas de computer use da API |
| Política | `PolicyEngine`: classifica cada ação em `allow` / `confirm` / `deny` (defesa em profundidade, não garantia) |
| Ação mutante | Ação que pode alterar algo: cliques, drag, mouse down/up, `type`, `key`, `hold_key`, `scroll`, `open_application` |
| Cartão de confirmação | UI que apresenta **uma** ação mutante com alvo, miniatura, efeito pretendido ou incerteza, para Permitir/Negar |
| Snapshot (S0/S1) | Observação de alvo e estado antes de mostrar o cartão (S0) e imediatamente antes de executar (S1) |
| Revalidação | Comparação S0×S1 que invalida a aprovação se algo mudou |
| Gesto de decisão comprovado | O clique, o hotkey ou o AXPress no Permitir do cartão atual, comprovado pelo classificador; única interação isenta |
| Takeover | O usuário usa mouse ou teclado físicos durante a execução; o agente pausa |
| Kill switch | Parada imediata por atalho, `Esc` ou botão |
| Dry-run | Modo em que as ações só são registradas, sem eventos reais |
| Ponto (pt) | Unidade lógica de tela do macOS; pixel (px) é a unidade da imagem enviada ao modelo |

## Premissas
| # | Premissa | Justificativa |
|---|---|---|
| P1 | App nativo Swift 6 / SwiftUI + AppKit, macOS 14+ | ScreenCaptureKit (`SCScreenshotManager`), CGEvent, AX API, Speech e menu bar exigem nativo; macOS 14 é o mínimo para `SCScreenshotManager` |
| P2 | Build com SwiftPM + `scripts/bundle.sh` (sem `.xcodeproj`) | O ambiente tem apenas Command Line Tools; um agente de código edita `Package.swift` com segurança |
| P3 | Provedor do MVP: Claude Messages API + `computer_toolset_20260801`, via HTTP cru (URLSession), atrás de uma camada `ProviderAdapter` neutra | Não há SDK oficial da Anthropic em Swift; a camada permite avaliar outros provedores depois (ADR-0006) |
| P4 | Modelo padrão **`claude-sonnet-5-5`**, selecionável entre os modelos que passarem no teste de compatibilidade (Opus 5.5, Haiku 5.5 e versões mais novas); `effort` explícito (padrão `medium`) | Pedido do usuário ("Sonnet compatível"); compatibilidade e preços na [spec 11](11-providers-models-cost.md) |
| P5 | O agente roda na sessão real do usuário, com salvaguardas (ver ADR-0005) | É a proposta do produto; a doc da API recomenda VM, por isso o consentimento e as salvaguardas são explícitos |
| P6 | Só uso local/dev: sem notarização, distribuição ou multiusuário | Protótipo |
| P7 | UI em pt-BR, com strings localizáveis; voz em pt-BR e en-US | Público do repositório |
| P8 | API key do usuário guardada no Keychain | Sem backend próprio |
| P9 | MVP somente no display principal | Simplifica coordenadas e captura |

Ambiente de referência verificado em 2026-12-22 (**o app é para este Mac**): MacBook Pro 16" 2019, Intel Core i9-9980HK (8 núcleos/16 threads, AVX2, sem AVX-512), 64 GB de RAM, AMD Radeon Pro 5300M de 4 GB + Intel UHD 630, macOS 26.7.3 (Tahoe, a última versão principal para Intel), Retina 3072×1920 px (1536×960 pt), Swift 6.3 via CLT. Detalhes e implicações na [spec 11](11-providers-models-cost.md#1-este-mac).

## Decisões em aberto
Cada uma tem um **padrão provisório**, que o executor usa até o usuário decidir. Ao resolver uma decisão, atualize esta tabela e o CHANGELOG.

| ID | Decisão | Padrão provisório | Quem decide / quando |
|---|---|---|---|
| D1 | Modelo e effort padrão | `claude-sonnet-5-5`, `effort: "medium"`; no roteiro E2E medir também Sonnet `low`/`high`, `claude-opus-5-5` `medium` e `claude-haiku-5-5` `medium` (sucesso, passos, latência, tokens e custo estimado) | Usuário, após T21 |
| D2 | Atalhos globais | Invocar `⌃⌥Space`; parar `⌃⌥⌘.` (+ `Esc` só durante a execução); push-to-talk `⌃⌥V` | Usuário; configurável |
| D3 | Voz: revisar ou enviar ao soltar | **Decidido (usuário, 2026-12-22):** enviar ao soltar (`voice.autoSend = true`), para conversa; opção de revisar antes nos Ajustes | — |
| D4 | Log de sessão | Ligado, sem imagens, retenção de 7 dias | Usuário |
| D5 | Listas de apps bloqueados / alto risco | Ver [07-safety-privacy.md](07-safety-privacy.md#listas-padrão-de-apps) | Usuário; editável em Ajustes |
| D6 | Assinatura local | Certificado autoassinado "AeroPilot Dev"; fallback ad-hoc | Usuário cria o certificado (passo manual em T00) |
| D9 | Segundo provedor (OpenAI Responses `computer`) | Fora do MVP; spike T22 após o MVP; adaptador T23 só se aprovado | Usuário, após T22 |
| D10 | Modelo local | Fora do MVP, não padrão; benchmark opcional T24 com instalação aprovada pelo usuário | Usuário decide se roda T24 |
| D11 | Teto de gasto estimado por tarefa | US$ 2,00, editável ou desligável; alerta mensal desligado | Usuário |
| ~~D12~~ | Codex como backend | **Não integrar:** sem API documentada de Computer Use para terceiros; fica como alternativa de produto, de uso independente (spec 11 §2.3) | — |
| ~~D13~~ | Primeiro marco executável | **Decidido (usuário, 2026-12-22):** fatia fina [F0](../backlog/F0-fatia-fina.md) antes do T01: protótipo conversacional (push-to-talk + balões na tela), confirmação de toda ação mutante, dry-run inicial, limitações temporárias documentadas | — |
| ~~D14~~ | Respostas faladas (TTS) | **Decidido:** opcional desde a F0, desligado por padrão (`voice.speakReplies = false`) | — |
| ~~D8~~ | Modo de confirmação padrão | **Decidido (usuário, 2026-12-22):** `.all`, ou seja, confirmar toda ação mutante, uma por vez, com revalidação; o usuário pode mudar para `.riskyOnly` depois, com aviso | — |
| ~~D7~~ | `fallbacks: "default"` (beta `server-side-fallback-2026-07-01`) | **Resolvida na F0.3 (2026-12-22): desligado.** A doc viva não confirma que o modelo de fallback aceita o computer toolset; sem confirmação, fica desligado (ver CHANGELOG). Reavaliar só com teste live | — |

## Mapa das specs
| Arquivo | Conteúdo |
|---|---|
| [01-product.md](01-product.md) | Persona, jornadas, requisitos funcionais RF01–RF16, UX e textos |
| [02-architecture.md](02-architecture.md) | Módulos, dependências, diagramas e fluxo de um passo |
| [03-agent-loop.md](03-agent-loop.md) | Máquina de estados, protocolo da API, system prompt e ferramentas próprias |
| [04-interfaces.md](04-interfaces.md) | Protocolos Swift, tipos, JSON schemas, Settings e formato do log |
| [05-perception-actuation.md](05-perception-actuation.md) | Captura, redimensionamento, coordenadas, eventos e tabela de teclas |
| [06-voice.md](06-voice.md) | Push-to-talk on-device |
| [07-safety-privacy.md](07-safety-privacy.md) | Permissões, ameaças, política, confirmação e privacidade |
| [08-nfr.md](08-nfr.md) | Requisitos não funcionais |
| [09-testing.md](09-testing.md) | Estratégia de testes e roteiro E2E |
| [10-roadmap.md](10-roadmap.md) | MVP e fases futuras |
| [11-providers-models-cost.md](11-providers-models-cost.md) | Este Mac; avaliação de Anthropic, OpenAI, Codex e modelo local (evidências × hipóteses); escolha de modelo; uso e custo |
| [CHANGELOG.md](CHANGELOG.md) | Mudanças nas specs |
| [../adr/](../adr/) | Decisões de arquitetura |
| [../backlog/README.md](../backlog/README.md) | Backlog ordenado |
