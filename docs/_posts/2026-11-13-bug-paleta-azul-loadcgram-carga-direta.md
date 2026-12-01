---
layout: post
title: "Corrigindo Sprites Azuis: Bug de 16-bit no LoadCGRAM e Carga Direta na CGRAM"
date: 2026-11-13
categories: snes 65816
---

Logo após reorganizar os segmentos da ROM e remover o alinhamento de página no `MemoryMap.cfg`, todos os sprites e personagens do jogo ficaram completamente azuis, indicando perda da paleta de cores na CGRAM.

O deslocamento dos endereços na ROM expôs um bug oculto na rotina `LoadCGRAM`: ela executava a comparação de término `cpy NumBytes` com o registrador de índice `Y` em modo de 16 bits (`.I16`), mas o parâmetro `NumBytes` passado na pilha ocupava apenas 1 byte (`$20`). Com isso, a CPU lia o byte seguinte da pilha (parte do endereço de `ColorData`) como o byte alto do contador, ultrapassando os 32 bytes da paleta e sobrescrevendo toda a CGRAM com lixo da ROM.

```65816
        lda #$80                ; Índice inicial da paleta de sprites na CGRAM
        sta CGADD
        ldx #0
@LoadSpritePalLoop:
        lda f:ColorData, x      ; Endereçamento longo de 24-bit (f:)
        sta CGDATA
        inx
        cpx #32                 ; 32 bytes (16 cores x 2 bytes)
        bcc @LoadSpritePalLoop
```

Substituímos a chamada `jsr LoadCGRAM` em `Init.s` por um loop direto escrevendo nos registradores de hardware `CGADD` e `CGDATA`, utilizando endereçamento longo de 24 bits (`f:ColorData`) para garantir a leitura exata do banco e offset independentemente de realocações na ROM.

Regra de ouro: ao usar registradores de índice em 16 bits (`rep #$10`), nunca compare `CPX` ou `CPY` contra uma variável de 1 byte na memória ou na pilha, pois a CPU sempre lerá 2 bytes consecutivos.