# T13 — AgentLoop, máquina de estados e system prompt

**Depende de:** T05, T12 · **RFs:** RF08, RF09, RF12 · **Specs:** [03-agent-loop.md](../specs/03-agent-loop.md) (completa), [04-interfaces.md](../specs/04-interfaces.md#agentloop-api-pública) · [spec 11](../specs/11-providers-models-cost.md)

## Objetivo
Orquestrar a sessão: requisições, estados, limites, cancelamento, pausa e retomada, continuação e eventos para a UI.

## Arquivos
- `Sources/AgentCore/AgentLoop.swift` (actor), `AgentStateMachine.swift` (transições puras), `Limits.swift`.
- `Sources/AgentCore/Resources/Prompts/system.pt-BR.md`: conteúdo da spec 03, incluindo a frase de intenção curta antes de cada ação mutante e uma ação por vez.
- `Sources/AgentCore/PromptProvider.swift`: carrega o recurso uma vez.

## Especificação
- Tabela de transições da spec 03, incluindo as linhas de confirmação, revalidação, parada e takeover.
- `AgentEvent.progress` só com blocos `text`; blocos `thinking` ficam só no histórico (append-only, byte-equivalentes).
- `tool_choice` conforme `confirmationMode` (`.all` → `disable_parallel_tool_use: true`).
- Continuação após cancelamento com `tool_result` "Interrompido pelo usuário." para pendências; nunca duas mensagens `user` seguidas.
- Limites: 50 passos, 600 s e 200k tokens de saída.
- Captura inicial respeitando o app bloqueado.

## Critérios de aceite
- [ ] Cenários S1–S13 e S3a–S3n da spec 09 passam.
- [ ] Snapshot test do request completo (`request_first_turn.json`) passa.

## Testes
- `AgentStateMachineTests`, `AgentLoopScenarioTests`, `PromptBuilderTests`.

## Complemento: uso, custo e troca de modelo ([ADR-0006](../adr/0006-provedores-modelos-e-custo.md))
Especificação: spec 03, [Limites](../specs/03-agent-loop.md#limites-rf12) e o parágrafo de `usage`; [spec 11](../specs/11-providers-models-cost.md) §6.
- Implementar `UsageMeter` (puro) e integrá-lo: cada `AgentResponse.usage` → meter → `AgentEvent.usage` e log.
- Teto por tarefa: checado antes de cada nova requisição; `completed(.costCapReached)`.
- `updateConfig` com provedor ou modelo diferente com conversa ativa → `newConversation()`.
- O loop consome apenas `TurnItem`; `.unsupported` vira resultado de erro explícito sem executar nada.

- [ ] `UsageMeterTests` e cenários S14–S17 (spec 09) passam.
- [ ] Nenhuma string da UI ou do resumo promete economia; custo sempre rotulado "estimativa".

## Fora do escopo
UI (T15/T16), hotkeys (T17), log em disco (T19).
