# T24 — Benchmark de modelo local neste Mac (opcional, pós-MVP)

**Depende de:** T21 · **RFs:** — · **Specs:** [11-providers-models-cost.md](../specs/11-providers-models-cost.md#24-modelo-local-neste-mac) §2.4 · **Decisão:** D10

> **Opcional e com instalação.** Exige aprovação explícita do usuário para instalar ferramentas e baixar modelos (vários GB; 57 GB livres hoje). Nada disso entra no app nem no repositório. Sugestão: llama.cpp com backend **Vulkan (MoltenVK)** ou só CPU; **não** usar o backend Metal nesta GPU (saída incorreta relatada na Radeon Pro 5300M: https://github.com/ggml-org/llama.cpp/issues/19563).

## Objetivo
Substituir as hipóteses da spec 11 §2.4 por medições neste MacBook Pro 2019 (i9-9980HK, 64 GB, Radeon Pro 5300M 4 GB).

## Especificação
- Modelos: um VLM pequeno de interface (3–4B), um de 7–8B (ex.: Qwen VL ou um modelo de GUI aberto com pesos de licença compatível) e, se couber no tempo, um MoE com poucos parâmetros ativos. Registrar licença de cada um.
- Entradas: 10 capturas estáticas de macOS em 1389×868 (das sessões de teste, sem dados pessoais) com o alvo correto anotado à mão.
- Medir por modelo e backend (CPU, Vulkan com descarga parcial): tempo de codificação da imagem, tempo até o primeiro token, tokens/s, RAM, temperatura e throttling aproximados, e **acerto de localização** (clique dentro do elemento-alvo).
- Comparar com o Sonnet 5.5 nas mesmas 10 capturas (acerto e latência), sem conclusão de economia.

## Arquivos
- `docs/spikes/T24-modelo-local.md` (relatório com tabela de resultados, versões, comandos e licenças).

## Critérios de aceite
- [ ] Hipóteses da spec 11 §2.4 marcadas como confirmadas ou refutadas, com números.
- [ ] Recomendação: arquivar, usar só como localizador (T25 restrito) ou adaptador experimental completo (T25).
- [ ] D10 atualizada + CHANGELOG. Nada instalado fica referenciado pelo build do app.

## Testes
Nenhum teste automatizado; o benchmark é manual e reproduzível pelo relatório.

## Fora do escopo
Integrar ao app (T25). Fine-tuning.
