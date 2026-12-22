# T20 — Voz push-to-talk

**Depende de:** T07, T15 · **RFs:** RF02 · **Specs:** [06-voice.md](../specs/06-voice.md)

> **Após a F0:** o push-to-talk com envio automático e a voz de resposta opcional já existem ([F0](F0-fatia-fina.md)); esta tarefa completa a spec 06 (idiomas, estados, erros, testes) e marca só o que tiver evidência.

## Objetivo
Ditar a instrução segurando um atalho, com reconhecimento **somente on-device**.

## Arquivos
- `Sources/VoiceInput/SpeechRecognizer.swift`: `SpeechInputting` com `AVAudioEngine` + `SFSpeechAudioBufferRecognitionRequest` (`requiresOnDeviceRecognition = true`).
- `Sources/AeroPilotApp/Voice/VoiceController.swift`: estados da UI, preenchimento do campo, `autoSend` (nunca enviar automaticamente com o agente em `running` ou com um cartão aberto), limite de 60 s.
- Registro do push-to-talk no `HotkeyService` (pressionar e soltar).

## Critérios de aceite
- [ ] E2E 10 (pt-BR).
- [ ] Sem on-device disponível → voz desabilitada com a mensagem da spec 06.
- [ ] Usar o push-to-talk com um cartão aberto é uma intervenção (C7) e não envia nada.

## Testes
- `VoiceControllerTests` com `FakeSpeechInput`: parciais, final, erro, autoSend ligado e desligado, bloqueio durante `running` e com cartão aberto.

## Fora do escopo
TTS (Fase 2).
