# ADR-0004 — Privacidade: capturas só em memória, logs sem imagens nem segredos

- **Status:** aceito
- **Data:** 2026-12-22
- **Relacionados:** [07-safety-privacy.md](../specs/07-safety-privacy.md#privacidade), [04-interfaces.md](../specs/04-interfaces.md#formato-do-log-jsonl), T08, T19

## Contexto
Capturas de tela contêm dados pessoais e de terceiros (e-mails, documentos, mensagens). Precisam ir para a API do modelo para o agente funcionar, mas não precisam ficar no disco. Logs são úteis para depuração e métricas, mas também podem vazar conteúdo.

## Decisão
- Capturas (para o modelo, a miniatura do cartão e os hashes de revalidação) ficam **só em memória** e são descartadas após o uso. Miniaturas, hashes e snapshots **nunca** são enviados à API.
- Nenhuma captura é feita com um app bloqueado em primeiro plano.
- O log de sessão em JSONL é local, **sem imagens, base64, API key ou headers**. O texto de `type` é truncado em 40 caracteres e omitido em apps de alto risco ou campos seguros. Retenção de 7 dias e botão "Apagar histórico".
- O modo debug (salvar capturas) é opt-in e mostra um aviso persistente na UI.
- Sem telemetria, analytics ou crash reporting de terceiros.
- A API key fica no Keychain (`WhenUnlockedThisDeviceOnly`).
- O áudio da voz nunca é persistido nem transmitido; o reconhecimento é on-device.
- O consentimento explícito no onboarding diz o que vai para a Anthropic.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Gravar todas as capturas para replay/depuração | Risco de vazamento alto, sem necessidade no MVP |
| Log com texto digitado completo | Pode conter dados sensíveis |
| Telemetria anônima | Fora do escopo; exigiria política e consentimento próprios |

## Consequências
- (+) Superfície de vazamento local mínima.
- (−) Depuração de falhas visuais exige ligar o modo debug e reproduzir.
- (−) Não há replay de sessões no MVP.
