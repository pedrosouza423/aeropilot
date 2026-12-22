# 11 — Provedores, modelos, modelo local, uso e custo

Avaliação feita em **2026-12-22** para **este Mac**. Cada afirmação está marcada como:
- **[E] evidência**: verificada neste Mac ou em documentação ou fonte citada;
- **[H] hipótese**: estimativa sem benchmark neste hardware, a confirmar por medição.

Preços, modelos e recursos mudam: reconfirme na doc viva antes de implementar as tarefas que dependem deles.

## 1. Este Mac
| Item | Valor | Tipo |
|---|---|---|
| Modelo | MacBook Pro 16" 2019 (`MacBookPro16,1`) | [E] `system_profiler` |
| CPU | Intel Core i9-9980HK, 8 núcleos / 16 threads, 2,4 GHz base; AVX2, FMA, F16C; **sem AVX-512** | [E] `sysctl` |
| RAM | 64 GB | [E] `sysctl hw.memsize` (bate com a informação do usuário) |
| GPU | AMD Radeon Pro 5300M, **4 GB** de VRAM, Metal 3; Intel UHD Graphics 630 integrada | [E] `system_profiler` |
| Tela | Retina 3072×1920 px (1536×960 pt) | [E] |
| Disco | 57 GB livres | [E] `df` |
| Sistema | macOS 26.7.3 (Tahoe) | [E] `sw_vers` |
| Ciclo de vida | O macOS Tahoe 26 é a **última versão principal para Macs Intel**; as atualizações de segurança devem continuar por cerca de três anos (estimativas apontam para 2028). Já existe a 26.7.4 com correções de segurança | [E] [Six Colors](https://sixcolors.com/post/2025/06/macos-tahoe-is-the-last-release-to-support-intel/), [MacRumors](https://macrumors.com/2026/12/16/apple-fixes-security-vulnerabilities-on-older-macs); a data final é [H] |

Implicações: o app deve continuar mirando macOS 14+, sem depender de recursos exclusivos de Apple Silicon. Por exemplo, o MLX e o framework on-device da Apple não estão disponíveis em Intel; isso é [E] para o MLX no Ollama, que exige Apple Silicon ([Ollama](https://registry.ollama.ai/blog)), e conhecimento geral para os demais. Recomenda-se instalar a 26.7.4, ação do usuário fora deste projeto.

## 2. Opções de "cérebro" do agente

### 2.1 Anthropic Claude (Messages API + `computer_toolset_20260801`)
- [E] O toolset é GA, sem header beta, e é o **único** formato aceito pelos modelos atuais na API da Anthropic. A lista da doc inclui `claude-sonnet-5-5`, `claude-sonnet-5-6`, `claude-opus-5-5`, `claude-opus-5-6` e `claude-haiku-5-5`; os modelos 4.x usam a versão antiga. Fonte: [computer use tool](https://platform.claude.com/docs/en/agents-and-tools/tool-use/computer-use-tool.md).
- [E] Formato documentado: 17 ações, lotes com semântica de erro definida, `disable_parallel_tool_use` para uma ação por turno, limites de imagem (até 2.576 px e 4.784 tokens visuais), nota sobre Retina em macOS.
- [E] **Custo extra fixo:** declarar o toolset adiciona **cerca de 4.500 tokens de entrada por requisição** (cerca de 4.520 nos modelos 5.5); desativar `zoom` remove cerca de 410. Capturas são cobradas como imagem de entrada; o campo `usage` da resposta traz a contagem exata. Fonte: [pricing](https://platform.claude.com/docs/en/about-claude/pricing.md).
- [E] Preços (USD por milhão de tokens, consultados em 2026-12-22):

| Modelo | Entrada | Saída | Leitura de cache | Escrita de cache (5 min) |
|---|---|---|---|---|
| `claude-sonnet-5-5` | 2,00 | 10,00 | 0,10 | 2,50 |
| `claude-opus-5-5` | 4,00 | 20,00 | 0,20 | 5,00 |
| `claude-haiku-5-5` (até 100k tokens no prompt) | 0,10 | 0,50 | 0,01 | 0,125 |

- [E] Restrições da API relevantes para o Sonnet 5.5: `thinking: {type: "disabled"}` dá erro 400 (o desenho usa `adaptive`); `tool_choice` `any`/`tool` dá 400 (o desenho usa `auto`); computer use só pelo toolset. **O desenho atual já é compatível.**
- [H] Qualidade relativa de Sonnet, Opus e Haiku nas tarefas do AeroPilot: só o roteiro E2E (T21) dirá.
- **Integração:** já especificada nas specs 03 e 04 (adaptador Anthropic).

### 2.2 OpenAI (Responses API, ferramenta `computer`)
- [E] A API tem uma ferramenta de computer use própria: `tools: [{"type": "computer"}]` na Responses API. O modelo devolve um item `computer_call` com **uma lista ordenada de ações** (`click`, `double_click`, `drag`, `move`, `scroll`, `keypress`, `type`, `wait`, `screenshot`), e a aplicação responde com `computer_call_output` contendo `{"type": "computer_screenshot", "image_url": "data:image/png;base64,…", "detail": "original"}`. Fonte: [OpenAI computer use guide](https://developers.openai.com/api/docs/guides/tools-computer-use.md).
- [E] Os exemplos oficiais usam o modelo `gpt-6.2-sol`; a página não traz a lista completa de modelos compatíveis ("use a model that supports the computer tool"). Os ambientes de exemplo são **sandboxes hospedados** (navegador e desktop Linux); a página **não menciona macOS**.
- [E] A página cita "pending API safety checks", que a aplicação precisa tratar com aprovação humana.
- [H] Pela leitura parcial da página, não há um controle documentado de "uma ação por turno" equivalente a `disable_parallel_tool_use`. A revisão por ação ainda é possível executando e confirmando ação a ação dentro do `computer_call`, mas a regra de observação fresca (spec 07) forçaria descartar o restante da lista após cada ação mutante. A ferramenta tem semântica de erro e de lote diferente da Anthropic.
- [H] Preços e retenção de dados: não verificados nesta avaliação. A página diz que `store: false` "não remove toda forma de retenção".
- **Integração:** possível, com um **adaptador de provedor** próprio, porque protocolo, formato de ações, retorno de captura e checagens de segurança são diferentes. Exige uma investigação de compatibilidade (spike) antes de qualquer compromisso.

### 2.3 Codex (OpenAI)
- [E] Codex é uma **família de produtos** (app de desktop agora integrado ao ChatGPT, CLI, extensão de IDE, nuvem), não um modelo de API. O **Computer Use** é um recurso do **app ChatGPT para desktop** (macOS e Windows, em regiões suportadas), com permissões de Gravação de Tela e Acessibilidade. Ele não automatiza terminais nem o próprio ChatGPT. Fonte: [Computer Use](https://learn.chatgpt.com/docs/computer-use).
- [E] Há um Codex SDK e um "app-server" para controlar agentes Codex localmente, mas a documentação lida **não mostra Computer Use acessível por eles**. Fontes: [Codex SDK](https://learn.chatgpt.com/docs/codex-sdk), [App Server](https://learn.chatgpt.com/docs/app-server).
- [E] O uso via plano ChatGPT consome a cota do plano; sessões com API key são cobradas pela API. Fonte: [pricing](https://learn.chatgpt.com/docs/pricing).
- [H] Não está documentado se o Computer Use roda em **Macs Intel**, qual macOS mínimo exige nem qual plano é necessário.
- **Conclusão:** o Codex **não é um backend integrável** ao AeroPilot pelo que está documentado. Ele é um **produto alternativo**, que o usuário pode testar por conta própria em paralelo, sem relação com este código. Para usar modelos da OpenAI *dentro* do AeroPilot, o caminho é a Responses API (2.2).

### 2.4 Modelo local neste Mac
**Evidências:**
- [E] Há modelos abertos voltados a computer use. Os agregadores apontam pontuações altas no OSWorld-Verified para modelos abertos grandes (ex.: família Qwen 3.8, Kimi K3), mas os números são em boa parte autodeclarados e conflitantes entre fontes. Modelos menores voltados à interface (Holo2-8B, ShowUI, variantes de 3B) também existem. Fontes: [llm-stats OSWorld-Verified](https://llm-stats.com/benchmarks/osworld-verified), [Simular: open-source CUAs](https://platform.simular.ai/compare/open-source-computer-use-agents), [ShowUI](https://github.com/showlab/ShowUI).
- [E] No llama.cpp, o **backend Metal produz saída incorreta nesta GPU** (Radeon Pro 5300M), apesar de números de benchmark plausíveis; o **Vulkan via MoltenVK** funciona, com cuidados (sem flash attention, contexto menor, risco de estourar a VRAM). Fontes: [issue #19563](https://github.com/ggml-org/llama.cpp/issues/19563), [guia Vulkan em Mac Intel](https://gist.github.com/khalidhalba-jhu/d066c664e2b3386856d38464cf636692).
- [E] A aceleração do Ollama em GPU AMD no macOS não está documentada; o caminho MLX exige Apple Silicon. Fonte: [Ollama GPU docs](https://docs.ollama.com/gpu).
- [E] Medições públicas de modelos de visão em CPU apontam **dezenas de segundos por imagem** só para codificá-la (ex.: cerca de 33 s com Qwen2-VL 7B num CPU de desktop, em um build antigo). Fontes: [Qwen2-VL em CPU](https://zenn.dev/syoyo/articles/ced4c9bfeefeb2), [melhorias de visão em x86](https://rohitai.com/blog/llama-cpp-b11398-x86-tinyblas-k-tail-vision-performance).

**Hipóteses (sem benchmark neste Mac):**
- [H] **Memória:** 64 GB comportam um modelo de 7–8B (cerca de 5–6 GB em Q4) ou de 27–35B (cerca de 16–22 GB em Q4) na RAM. A VRAM de 4 GB não comporta nem um 7B de visão inteiro, então a GPU ajudaria pouco, com descarga parcial.
- [H] **Latência por passo:** a captura de 1389×868 vira cerca de 1.550 tokens de imagem. No i9 só em CPU (AVX2), estima-se de 20 s a mais de 2 min por passo para modelos de 3–8B, e de minutos por passo para 27B denso. Um MoE com cerca de 3B ativos gera texto mais rápido, mas o processamento da imagem e do prompt continua lento. Para uma tarefa de 15–30 passos com revisão humana a cada ação, isso é **inviável para uso interativo**.
- [H] **Qualidade:** modelos pequenos que cabem com latência razoável têm desempenho bem inferior aos modelos de fronteira em tarefas de várias etapas. São mais plausíveis como **localizadores de elementos** ("onde clicar") do que como agente completo.
- [H] **Térmica e bateria:** inferência prolongada em CPU neste notebook deve causar throttling, ruído e consumo alto.

**Conclusão:** um modelo local **não é viável como cérebro do MVP** neste hardware, por latência e qualidade estimadas, e isso não muda sem benchmark. Ele pode ser **avaliado como experimento opcional** (T24), fora do caminho crítico, medindo latência e acerto num conjunto pequeno de tarefas. **Nunca é imposto:** o provedor padrão continua remoto e escolhido pelo usuário. Privacidade melhor (capturas não saem do Mac) é a principal vantagem e justifica o experimento.

## 3. Matriz de compatibilidade
| Critério | Anthropic Sonnet/Opus/Haiku 5.5 | OpenAI Responses `computer` | Codex (app) | Local (llama.cpp, Vulkan/CPU) |
|---|---|---|---|---|
| Integrável no AeroPilot | Sim [E] | Sim, com adaptador novo [E] | **Não documentado** [E] | Sim, com adaptador e protocolo próprio [H] |
| Protocolo de computer use pronto | Toolset com 17 ações [E] | `computer_call` com lista de ações [E] | — (produto fechado) | Não; precisa de prompt e parser próprios [H] |
| Uma ação por turno | `disable_parallel_tool_use` [E] | Não documentado [H] | — | Controlado pelo prompt [H] |
| macOS desktop | Implementação é do AeroPilot [E] | Implementação é do AeroPilot; exemplos só em sandbox [E] | Sim, no app; suporte a Intel não documentado [H] | Implementação é do AeroPilot [E] |
| Uso e custo | `usage` por resposta + preços públicos [E] | Tokens; preços não verificados aqui [H] | Cota do plano [E] | Sem custo de API; custo de energia e tempo [H] |
| Latência por passo | Segundos [H, a medir] | Segundos [H] | — | Dezenas de segundos a minutos [H] |
| Capturas saem do Mac | Sim [E] | Sim [E] | Sim [H] | **Não** [E] |
| Esforço | Já especificado | Médio: adaptador + spike | Nenhum no código (uso separado) | Alto: instalação, adaptador, benchmark |

## 4. Recomendação
1. **MVP com Anthropic Claude, padrão `claude-sonnet-5-5`** (atende ao pedido de "Sonnet compatível" e já é compatível com o desenho), com `effort: "medium"` como ponto de partida [H] e **seleção de modelo** entre os que passarem na verificação de compatibilidade (Sonnet 5.5, Opus 5.5, Haiku 5.5 e versões mais novas que a Models API e o teste de compatibilidade aprovarem, ex.: Sonnet 5.6).
2. **Camada de provedor** (`ProviderAdapter`) desde o MVP, para que um segundo provedor não exija reescrever o loop. O MVP só implementa o adaptador Anthropic.
3. **OpenAI Responses `computer`:** spike de compatibilidade **depois do MVP** (T22); adaptador só se o spike passar nos critérios (T23).
4. **Codex:** não integrar; registrar como alternativa de produto que o usuário pode avaliar fora do AeroPilot.
5. **Modelo local:** fora do MVP; benchmark opcional (T24) com instalação aprovada pelo usuário; adaptador experimental só se os números justificarem (T25).

Nada aqui é promessa de economia: os custos dependem do modelo, do número de passos, do tamanho do histórico e do cache, e só serão conhecidos depois de medidos.

## 5. Escolha de modelo (requisitos)
- **Seletor** em Ajustes e no painel: provedor (MVP: só Anthropic) e modelo.
- **Descoberta:** `GET /v1/models` (Models API) lista os modelos da conta; um modelo só aparece como "compatível" se: (a) a capacidade de visão estiver informada e (b) o **teste de compatibilidade** passar.
- **Teste de compatibilidade** (botão "Testar modelo", ação explícita do usuário): uma requisição mínima com o toolset, `disable_parallel_tool_use` e uma imagem de 64×64, verificando que não há erro 400 e que a resposta segue o protocolo. Antes de rodar, a UI mostra o **custo estimado** (cerca de 4,6k tokens de entrada; na ordem de US$ 0,01 no Sonnet 5.5) [E para os tokens do toolset; o valor em dólar é cálculo].
- O resultado fica guardado por modelo com data; um novo teste é sugerido após 30 dias ou após um erro 400 do modelo.
- Uma troca de modelo no meio de uma sessão inicia **nova conversa**, porque os blocos de thinking ficam presos ao modelo (preserved thinking).
- **Effort** configurável por modelo (padrão `medium`).

## 6. Acompanhamento de uso e custo (requisitos)
- **Fonte de verdade da contagem:** o campo `usage` de cada resposta (`input_tokens`, `output_tokens`, que inclui os de thinking, `cache_creation_input_tokens`, `cache_read_input_tokens`). O **valor cobrado** de fato fica no Console da Anthropic; o AeroPilot mostra uma **estimativa**.
- **Tabela de preços local** (`PriceTable`) em JSON, com os valores da §2.1, a **data e a URL da fonte**, editável em Ajustes. A UI mostra "estimativa baseada em preços de <data>" e avisa se a tabela tiver mais de 60 dias ou se o modelo não estiver nela (custo "desconhecido", nunca zero).
- **Exibição:** por passo (no log), por tarefa (rodapé do painel e resumo final), por dia e por mês (Ajustes → Uso), com tokens por categoria e custo estimado em USD.
- **Teto por tarefa** (opcional, padrão **US$ 2,00**, editável ou desligável): ao atingir o valor estimado, a tarefa para com o resumo "Limite de gasto estimado atingido". É um limite de segurança, não otimização; como a estimativa pode diferir da cobrança, o teto é aproximado.
- **Alerta mensal** opcional (aviso, sem bloqueio) quando a estimativa do mês passar de um valor definido pelo usuário.
- **Fórmula de referência** (para conferência e para entender o custo, não como promessa):
  - requisição *k* ≈ prefixo fixo (system + toolset ≈ 4,5k + ferramentas próprias) + histórico (≈ 1.550 tokens por captura de 1389×868 + texto) + saída (texto + thinking);
  - como o histórico não é podado no MVP, a entrada total cresce de forma aproximadamente **quadrática** com o número de passos; o cache de prompt reduz o preço dessa parte repetida **se** for atingido (o log registra `cache_read_input_tokens` para verificar).
  - Exemplo ilustrativo [H] para 20 passos no Sonnet 5.5: cerca de 0,5 M de tokens de entrada no total. Com cache quase sempre atingido, algo na faixa de **US$ 0,25–0,70** (dominado pela saída, que inclui thinking); sem cache, **acima de US$ 1**. No Opus 5.5, aproximadamente o dobro. **Valores a substituir pelas medições do T21.**
- **Prompt caching:** marcar o prefixo estável (system, ferramentas) e usar cache automático do histórico conforme a doc vigente. É uma prática para reduzir custo **quando funciona**; não é garantia.
- Sem Admin/Usage API no MVP (exige chave de admin); fica para a Fase 2, se for útil.

## 7. Requisitos para adaptadores futuros (OpenAI e local)
Um adaptador só é aceito se mantiver **todas** as garantias de segurança da spec 07:
- confirmação por ação, imediatamente antes de executar, com revalidação;
- regra de observação fresca (ações restantes de um lote são descartadas após uma ação mutante, com captura nova enviada ao modelo);
- mapeamento completo das ações para `InputAction`, com recusa de qualquer ação não mapeável (erro explícito, nunca uma aproximação silenciosa);
- tratamento das checagens de segurança do provedor como cartão de confirmação adicional;
- contagem de uso e custo (ou "desconhecido") por resposta;
- nenhuma regressão nos testes do core.
