---
layout: post
title: "Otimização de Tiles Vazios na OAM e Flips Horizontal/Vertical no SNES"
date: 2026-11-26
categories: snes 65816
---

Nas matrizes de layout 4x4 dos inimigos (especialmente no `PreSpawning`, onde a maior parte da grade é transparente), o uso do tile `$00` obrigava a reservar um bloco 16x16 vazio na VRAM no YY-CHR e ainda consumia slots de OAM e limite de sprites por scanline. Além disso, era necessário espelhar tiles individualmente dentro da matriz.

Para o PPU do SNES, o tile `$00` não é ignorado automaticamente, sendo renderizado normalmente. Já o byte de atributos de cada entrada da OAM (`vhoopppc`) controla o espelhamento por bits individuais: o bit 6 (`$40`) ativa o flip horizontal e o bit 7 (`$80`) ativa o flip vertical.

```65816
; Checagem de tile sentinela $FF no RenderMeleeCrabSprites:
iny
iny
lda [DP_MELEE_CRAB_LAYOUT_PTR], y
cmp #$FF
beq @SkipEmptyTile
```

Adotamos `$FF` como código sentinela nas matrizes de layout para pular a gravação na OAM em `RenderMeleeCrabSprites`, liberando o bloco `$00` do YY-CHR e reduzindo overdraw. Para espelhar sprites na tabela a partir do atributo base `$31`, aplicamos `$71` (`+$40`) para flip horizontal, `$B1` (`+$80`) para flip vertical e `$F1` (`+$C0`) para ambos.