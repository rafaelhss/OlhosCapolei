---
layout: post
title: "Transferência de Sprites para VRAM em 16 bits e Alinhamento na Stack"
date: 2026-10-16
categories: snes 65816
---

Ao adicionar novos sprites (a partir do sprite 13) no projeto, os gráficos não eram carregados corretamente na memória de vídeo (VRAM) porque o tamanho da transferência configurado no `Init.s` precisava suportar mais de 255 bytes e a rotina `LoadVRAM` no `ppu.s` lia os argumentos da pilha em 16 bits.

No formato gráfico 4BPP do SNES, cada tile de 8x8 pixels ocupa 32 bytes. Ao ultrapassar 8 tiles (256 bytes), o valor total estoura o limite de 8 bits. Como o registrador de índice `Y` na rotina `LoadVRAM` opera em modo 16 bits (`.I16`), a instrução `cpy NumBytes` lê obrigatoriamente dois bytes consecutivos da Stack. Sem reservar 2 bytes para `NumBytes` no mapeamento da pilha, a comparação lia o byte do tamanho misturado com o endereço de origem (`SrcPointer`), corrompendo o contador do loop.

```65816
; Em Init.s: empilha o tamanho total em 16 bits (ex: 2048 bytes)
rep #$20
lda #$0800
pha
sep #$20

; Em ppu.s: offsets ajustados na Stack para 2 bytes de NumBytes
NumBytes    = $07       ; Ocupa $07 e $08
SrcPointer  = $09       ; Ocupa $09 e $0a
DestPointer = $0b       ; Ocupa $0b e $0c
```

A solução foi empilhar o tamanho da transferência em modo de 16 bits (`#$0800`) no `Init.s` e alinhar os offsets locais da Stack no `ppu.s` (`$07`, `$09` e `$0b`), garantindo que `cpy NumBytes` compare `Y` exclusivamente com os dois bytes do tamanho solicitado.

Regra de ouro: sempre que a transferência para a VRAM ultrapassar 255 bytes, trate `NumBytes` como um valor de 16 bits e reserve 2 bytes para ele no mapeamento da Stack.