---
layout: post
title: "Corrupção de Pilha no 65816: Descasamento entre PEA e PLA em Modo 8-bit"
date: 2026-11-07
categories: snes 65816
---

Durante o desenvolvimento do meu jogo para Super Nintendo, encontrei um bug crítico de estabilidade: o jogo iniciava normalmente, mas após cerca de um minuto de execução começava a exibir tiles aleatórios na tela e travava completamente. Esse comportamento idêntico tanto no emulador Mesen quanto no hardware real indicava um problema estrutural de gerenciamento de memória.

A causa raiz estava no vazamento contínuo da pilha (Stack Overflow) no `GameLoop` dentro de `Main.s`, causado pelo descasamento de tamanho de dados ao passar parâmetros para a rotina `DrawVaderCrab`. A instrução `pea` sempre empilha 2 bytes (16 bits), mas logo após o retorno de `jsr DrawVaderCrab`, o código executava um `pla` enquanto o acumulador estava configurado em 8 bits (`.a8`). Como o `pla` em 8 bits retira apenas 1 byte, sobrava 1 byte órfão na pilha por chamada; repetido para `VaderCrab` e `RapaCrab` a 60 quadros por segundo, a pilha rapidamente invadia a RAM de variáveis e corrompia os endereços de retorno.

```65816
; --- RENDERIZAÇÃO DO VADERCRAB ---
pea .loword(VaderCrab)          ; Empilha parâmetro (2 bytes)
jsr DrawVaderCrab
rep #$20                        ; Transiciona temporariamente para 16-bit
pla                             ; Puxa os 2 bytes corretos da pilha
sep #$20                        ; Retorna para 8-bit
.a8
```

Para resolver o problema no `Main.s`, envolvemos a limpeza da pilha com `rep #\$20` antes do `pla` e `sep #\$20` (com a diretiva `.a8`) logo em seguida, garantindo que o acumulador estivesse em 16 bits no momento de remover os 2 bytes empilhados pelo `pea`. Também validamos que a rotina `DrawVaderCrab` em `VaderCrab.s` acessa o parâmetro corretamente via `3,s` e finaliza estritamente com `rts`, delegando a limpeza ao chamador.

Regra de ouro extraída: no processador 65816, instruções como `pea` operam fixamente em 16 bits, enquanto `pla` depende da flag M do registrador de status — sempre garanta que a largura do acumulador corresponda exatamente à quantidade de bytes empilhados antes de limpar a pilha.