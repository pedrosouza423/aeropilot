# 06 — Voz (push-to-talk)

## Escopo do MVP
- **Entrada** por voz (fala → texto), com **envio automático ao soltar** por padrão (D3), para conversar. As respostas aparecem em balões na tela ([F0](../backlog/F0-fatia-fina.md#balões)).
- **Resposta falada opcional** (D14): `AVSpeechSynthesizer` com voz do sistema pt-BR, desligada por padrão (`voice.speakReplies`); lê só balões de mensagem e pergunta; nunca fala enquanto o push-to-talk está pressionado.
- **Push-to-talk:** segurar o atalho (padrão `⌃⌥V`) para ouvir; soltar para encerrar. Sem wake word e sem escuta contínua.
- Reconhecimento **on-device obrigatório** (`SFSpeechRecognitionRequest.requiresOnDeviceRecognition = true`). Se `SFSpeechRecognizer(locale:)?.supportsOnDeviceRecognition == false`, a voz fica **desabilitada** com o aviso "Reconhecimento de voz no dispositivo indisponível para <idioma>. Baixe o idioma em Ajustes do Sistema > Teclado > Ditado." Não há fallback para servidor.
- Idiomas: `pt-BR` (padrão) e `en-US`, configuráveis.

## Componentes
```swift
public protocol SpeechInputting: AnyObject {
  var events: AsyncStream<SpeechEvent> { get }
  func availability() -> SpeechAvailability          // .available | .notDetermined | .denied | .onDeviceUnsupported
  func requestAuthorization() async -> SpeechAvailability
  func start(locale: Locale) throws
  func stop()                                        // finaliza e emite .final
  func cancel()
}
public enum SpeechEvent: Sendable { case partial(String), final(String), level(Float), error(String) }
```
Implementação: `SpeechRecognizer` com `AVAudioEngine` (tap no `inputNode`, buffer de 1024) → `SFSpeechAudioBufferRecognitionRequest` (`shouldReportPartialResults = true`, `addsPunctuation = true`).

## Fluxo
1. Atalho pressionado (keyDown do hotkey Carbon) → se faltar autorização, pedir Microfone e Fala (primeiro uso) → `start`. O painel abre e mostra "Ouvindo…" com o medidor de nível.
2. `partial` atualiza o campo de texto ao vivo (substituindo o texto ditado, preservando o que o usuário já tinha digitado antes).
3. Atalho solto (keyUp) → `stop` → `final` fixa o texto. Com `voice.autoSend = true` (**padrão**) e texto não vazio, envia automaticamente e mostra a transcrição num balão por 2 s; com `false`, o foco fica no campo para Enter.
4. Limite de 60 s por fala; ao atingir, `stop` automático.
5. Durante a execução do agente, o push-to-talk ainda funciona para **preparar** a próxima mensagem, mas nunca envia automaticamente enquanto o agente está em `running`; o balão avisa "Mensagem guardada; envio quando a tarefa terminar." Uma pergunta aberta do `ask_user` é exceção: a fala vira a resposta.
6. Se o reconhecimento on-device não existir para o idioma **neste Mac** (verificar na F0.6), a voz fica desativada e o texto continua disponível; reconhecimento via servidor só com decisão explícita do usuário.

Hotkey com keyUp: Carbon `RegisterEventHotKey` + `kEventHotKeyReleased` (sem precisar de Monitoramento de Entrada).

## Estados da UI
`idle` → `requestingPermission` → `listening(level)` → `finalizing` → `idle`; erro → `error(message)` por 3 s.

## Privacidade
O áudio nunca é gravado em disco nem enviado à rede; só o texto final entra no pedido ao modelo. O log registra apenas "entrada por voz: sim/não".

## Erros
| Situação | Mensagem |
|---|---|
| Microfone negado | "Permita o microfone em Ajustes do Sistema > Privacidade e Segurança > Microfone." + botão |
| Fala negada | Idem, para Reconhecimento de Fala |
| Sem on-device | Ver acima |
| Nada reconhecido | "Não entendi. Tente de novo." |
| Motor de áudio falhou | "Não foi possível acessar o microfone." |

## Testes
- Unitário: a máquina de estados do controlador de voz com um `FakeSpeechInput` (parciais, final, erro, autoSend on/off, bloqueio de autoSend durante `running`).
- Manual: E2E cenário 10 ([09-testing.md](09-testing.md)).
