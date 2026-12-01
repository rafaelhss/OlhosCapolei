---
layout: post
title: "Conversão de Sprites 4bpp e Passagem de Parâmetros de 16 Bits na Pilha"
date: 2026-10-13
categories: snes 65816
---

Ao substituir o sprite original do tutorial por um novo personagem de 16x16 pixels convertido a partir de um PNG, o arquivo binário gerado ficou maior que os 128 bytes (`$80`) originais. Ao tentar alterar a carga para `lda #$100` no `Init.s`, o compilador `ca65` acusou `Range error (256 not in [0..255])`, e a tela exibia apenas a metade superior do sprite.

O SNES exige gráficos de sprites no formato planar 4bpp (16 cores por bloco de 8x8 pixels, ocupando 32 bytes por tile) enfileirados linearmente no arquivo binário. Como o arquivo `Init.s` inicia com o acumulador em 8 bits (`.a8`), ele não aceita valores acima de 255. Além disso, a subrotina `LoadVRAM` em `PPU.s` lê seus argumentos da pilha usando offsets fixos via Frame Pointer (`NumBytes = $07`, `SrcPointer = $08`, `DestPointer = $0a`), esperando um tamanho de apenas 1 byte.

```65816
; Em Init.s:
        rep #$20                ; muda A para 16 bits
        lda #$0100              ; carrega 256 bytes sem Range Error
        pha                     ; empilha 2 bytes na stack
        sep #$20                ; retorna A para 8 bits antes do jsr
        jsr LoadVRAM

; Em PPU.s (ajuste de offsets na pilha):
        NumBytes    = $07       ; ocupa 2 bytes ($07 e $08)
        SrcPointer  = $09       ; deslocado de $08 para $09
        DestPointer = $0b       ; deslocado de $0a para $0b
```

Convertemos o PNG sem otimização de tiles no SnesGFX para preservar a ordem linear dos blocos, ativamos temporariamente o modo de 16 bits (`rep #$20`) no `Init.s` para empilhar o tamanho `#$0100`, voltamos para 8 bits (`sep #$20`) antes de chamar `LoadVRAM` e reajustamos os offsets dos ponteiros na pilha dentro de `PPU.s`.