---
layout: post
title: "Restrições de Indexação por Y e Passagem de Parâmetros via Pilha no 65816"
date: 2026-11-04
categories: snes 65816
---

Ao refatorar as rotinas do inimigo (`MoveVaderCrab` e `DrawVaderCrab`) para suportar múltiplas instâncias na mesma tela (`VaderCrab` e `RapaCrab`), enfrentamos dois bloqueios: erros de compilação no `ca65` ao tentar usar `dec`, `inc` e `stz` indexados por `Y`, e conflito de registradores na rotina de desenho, que já utilizava `Y` para varrer os bytes de layout na ROM.

No conjunto de instruções do processador 65816, modificações diretas na memória em modo absoluto (`inc`, `dec`, `stz`) não possuem modo de endereçamento indexado por `Y` (são válidas apenas com `X`), exigindo manipulação explícita via acumulador. Além disso, para não colidir com o contador de tiles do loop gráfico, a pilha do sistema oferece endereçamento relativo (`lda $03, s`) que permite resgatar parâmetros sem ocupar registradores de índice.

```65816
        ; Na chamada (Main.s): empilha o endereço da struct
        pea .loword(VaderCrab)
        jsr DrawVaderCrab

        ; Dentro da rotina: resgata o parâmetro via Stack Relative (S+3 pula o retorno do JSR)
        rep #$20
        .a16
        lda $03, s
        sta z:DP_TEMP_CALC
        sep #$20
        .a8
```

Substituímos todas as instruções `inc`, `dec` e `stz` indexadas por `Y` pela sequência tradicional explícita (`lda` -> `clc`/`adc` ou `sec`/`sbc` -> `sta`). Para a passagem de parâmetros, utilizamos `pea` antes do `jsr` e recuperamos o ponteiro dentro da sub-rotina via `lda \$03, s` para a Direct Page (`DP_TEMP_CALC`), usando isolamento atômico (`phy`/`ply`) apenas no instante da leitura das coordenadas para manter o `Y` livre no loop de renderização.