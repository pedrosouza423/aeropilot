# ADR-0003 — Revisão humana por ação, com revalidação, e política determinística como defesa em profundidade

- **Status:** aceito (revisado em 2026-12-22 para o padrão conservador)
- **Data:** 2026-12-22
- **Relacionados:** [07-safety-privacy.md](../specs/07-safety-privacy.md), [04-interfaces.md](../specs/04-interfaces.md), T10, T11, T15, T16

## Contexto
O agente age no Mac real. O efeito de um clique ou de um texto **não é inferível com certeza** a partir de fora do app, principalmente em navegadores e apps web: o mesmo clique pode abrir um menu ou concluir uma compra. Listas de apps, detecção de campos de senha via AX e a classificação feita pelo modelo são úteis, mas falíveis; o modelo ainda pode ser manipulado por prompt injection. Além disso, aprovar uma ação planejada sobre uma tela que mudou (por um lote anterior, um pop-up ou uma intervenção do usuário) equivale a aprovar outra coisa.

## Decisão
1. **Padrão conservador:** `confirmationMode = .all`, ou seja, **toda ação mutante** passa por revisão humana. O usuário pode optar por `.riskyOnly` depois, com aviso e checkbox.
2. **Confirmação por ação, nunca por lote:** cada ação mutante tem seu próprio cartão, apresentado imediatamente antes da execução, com base numa observação fresca. No modo padrão, `disable_parallel_tool_use: true` faz o modelo propor uma ação por turno; o dispatcher também aplica a regra de observação fresca caso receba lotes.
3. **Cartão honesto:** mostra a ação exata e completa, o alvo (app, janela, elemento AX, miniatura com marcador), o efeito pretendido quando conhecido (tabela determinística ou nota do agente rotulada "não verificada", só de blocos `text`) e a **incerteza explícita** quando não é possível inferir o efeito.
4. **Aprovação amarrada:** o `ApprovalToken` vale para uma execução da ação revisada (instância exata + codificação canônica inequívoca, comparada byte a byte, mantida só em memória e nunca logada), no estado revisado (snapshot S0) e com o contador de intervenções da apresentação. Timeout nega.
5. **Revalidação antes de agir:** depois do Permitir, o AeroPilot restaura o estado de UI esperado (cartão oculto e não ativador, app alvo à frente, foco do app alvo intacto) e compara S1 com S0: app, janela, elemento, foco, hashes de região e tela (sem cursor e sem janelas do AeroPilot), intervenções, tempo e política. Qualquer divergência invalida e exige nova observação e nova confirmação.
6. **Isenção mínima e falha fechada:** só o **gesto de decisão comprovado** do cartão atual fica isento da detecção de intervenção. Qualquer outra interação, inclusive com a UI do AeroPilot, e todo evento ambíguo invalidam. Se o monitor não estiver disponível, nenhuma aprovação é possível.
7. **Política determinística (`PolicyEngine`) como defesa em profundidade:** nega o que é sabidamente proibido (apps bloqueados, `type` em campo seguro detectado), força confirmação no que é sabidamente arriscado e alimenta avisos. **Não é tratada como garantia**, e as limitações ficam documentadas.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Só política automática (confirmar apenas o "arriscado") como padrão | A classificação não prevê efeitos em navegadores e apps; o falso negativo é uma ação irreversível sem revisão |
| Confiar no modelo para pedir confirmação | O modelo pode errar ou ser manipulado; não é verificável |
| Aprovar o lote inteiro de uma vez | Ações posteriores do lote são planejadas sobre uma tela que muda; o usuário aprovaria às cegas |
| Ignorar toda interação com a UI do AeroPilot durante a confirmação | Mudanças de tarefa, ajustes ou cliques acidentais passariam despercebidos; a decisão precisa de um gesto comprovado |
| Rodar sempre em VM | Contraria a proposta do produto (ADR-0005); fica como recomendação para testes |

## Consequências
- (+) Nenhuma ação mutante acontece no padrão sem que o usuário a veja e aprove, no estado aprovado.
- (+) Lógica crítica (`PolicyEngine`, `ApprovalValidator`, `UserInputClassifier`, `ConfirmationComposer`) é pura e testável com fakes.
- (−) Mais fricção e latência: uma confirmação e uma requisição por ação. É aceito no MVP; a redução de fadiga fica para a Fase 2, medida com dados.
- (−) Falsos positivos de invalidação (animações, pop-ups de hover) geram repetições. É aceito, por ser o lado seguro.
- (−) Permanece uma janela de corrida residual de milissegundos entre a revalidação e o evento (documentada).
