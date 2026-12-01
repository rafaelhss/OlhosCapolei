---
layout: post
title: "Inversão horizontal (Flip) e trade-offs entre sprites 16x16, 16x32 e 32x64"
date: 2026-10-05
categories: snes 65816
---

Ao planejar a movimentação e o tamanho do personagem principal, avaliamos como aplicar o espelhamento (Flip) sem precisar reorganizar coordenadas manualmente e comparamos o impacto de usar sprites 16x16, 16x32 (estilo Mario Grande) ou 32x64.

Nos atributos da OAM (Byte 3), o Flip horizontal é controlado pelo bit 6 (`$40`). Se o sprite tiver o tamanho nativo do hardware (16x16 ou 32x32), a PPU espelha o bloco inteiro automaticamente. Porém, tamanhos como 32x64 exigem empilhar dois blocos de 32x32, o que desperdiça muita VRAM com pixels transparentes, consome rapidamente o limite físico de 34 tiles por linha da TV (Scanline Limit) e gera saltos visuais na colisão ao flipar perto de paredes.

```65816
lda #$70        ; Posição X
sta $2104
lda #$60        ; Posição Y
sta $2104
lda #$00        ; Índice do Tile
sta $2104
lda #$40        ; Bit 6 ligado (%01000000): Flip Horizontal nativo via hardware
sta $2104
```

Optamos por usar sprites 16x16 nativos para os inimigos comuns e empilhar dois blocos de 16x16 para formar um herói esguio de 16x32, reservando o tamanho 32x32 nativo apenas para o chefe de fase voador.

Regra de ouro: empilhar dois blocos de 16x16 (resultando em 16x32) mantém a coordenada X idêntica para ambos, permitindo usar o Flip nativo do hardware sem matemática extra de reposicionamento e economizando metade da VRAM em relação ao 32x32.