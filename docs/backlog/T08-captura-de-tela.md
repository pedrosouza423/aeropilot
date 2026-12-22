# T08 — Captura de tela (modelo + capturas locais)

**Depende de:** T03, T07 · **RFs:** RF03 · **Specs:** [05-perception-actuation.md](../specs/05-perception-actuation.md) (Captura, Zoom, Capturas locais para confirmação e revalidação)

## Objetivo
Implementar o `ScreenCaptureKitCapturer` (`ScreenPerceiving`) e as primitivas de captura local usadas pela miniatura e pelos hashes.

## Arquivos
- `Sources/MacPlatform/ScreenCaptureKitCapturer.swift`: `capture()` (display principal, escala 1, sem janelas do AeroPilot, **com** cursor para o modelo), `zoom(region:in:)` (resolução nativa da região).
- `Sources/MacPlatform/LocalCapture.swift`: `captureForHash(region: ScreenRect?) -> GrayscaleImage` (**sem cursor**, sem janelas do AeroPilot, sem barra de menus no caso de tela inteira) e `thumbnail(around:size:) -> Data` (PNG com marcador em cruz).
- `Sources/MacPlatform/ImageEncoding.swift`: redimensionamento com `ImageSizing.fit`, JPEG/PNG, conversão para cinza e reamostragem para o tamanho do dHash.

## Especificação
- Mesmo `SCContentFilter` (excluindo o app) em todas as capturas.
- Antes de qualquer captura, consultar o app em primeiro plano: se estiver bloqueado, lançar `PerceptionError.blockedApp` **sem capturar**.
- Liberar buffers imediatamente; nada é escrito em disco (exceto com `debug.saveScreenshots`).

## Critérios de aceite (manuais + log)
- [ ] A imagem para o modelo, no Mac de referência, tem 1389×868 e cabe nos limites.
- [ ] Painel e overlay nunca aparecem (verificado com o modo debug).
- [ ] As capturas de hash não têm cursor nem barra de menus.
- [ ] Captura com app bloqueado em primeiro plano → erro, sem captura.
- [ ] p95 da captura para o modelo < 250 ms; snapshot de hash < 150 ms.

## Testes
- `ImageEncodingTests` com `CGImage` sintético criado em memória (sem capturar a tela): redimensionamento, cinza, tamanho do dHash e PNG da miniatura com o marcador desenhado no pixel esperado.

## Fora do escopo
Composição do `TargetSnapshot` (T14).
