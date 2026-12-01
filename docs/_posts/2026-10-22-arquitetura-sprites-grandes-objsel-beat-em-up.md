---
layout: post
title: "Configurando sprites 16x16 e 32x32 no OBJSEL para personagens grandes estilo Beat 'em Up"
date: 2026-10-22
categories: snes 65816
---

Para criar um herói grande de 32x64 pixels (`BigHero`) inspirado em *TMNT: Turtles in Time*, encontramos dois problemas: os sprites apareciam fatiados em pedaços de 8x8 na tela e os blocos da segunda linha da tabela gráfica não apareciam por estarem transparentes na VRAM.

Com `OBJSEL` zerado (`%00000000`), o tamanho padrão dos sprites quando a High OAM Table está limpa é 8x8, exigindo manipulação complexa de bits nos 32 bytes finais da OAM para ativar o modo 16x16 individualmente. Além disso, o DMA de carga de gráficos em `Init.s` estava limitado a 1024 bytes (`#$0400`), cortando a transferência antes de alcançar os tiles do `BigHero` a partir do índice `$20` na VRAM.

```65816
; Em Init.s:
lda #$2000              ; Expande DMA da VRAM de 1KB para 8KB
; ...
lda #%01100000          ; $60: Define Pequeno = 16x16 e Grande = 32x32
sta OBJSEL

; Em BigHero.s (Grade de 4 fileiras de 16px = 64px de altura):
; Fila 1 (Y+0):  Tiles $20, $22 | Fila 2 (Y+16): Tiles $40, $42
; Fila 3 (Y+32): Tiles $60, $62 | Fila 4 (Y+48): Tiles $80/$82 ou $A0/$A2
```

Alteramos o `OBJSEL` globalmente para `%01100000` (`#\$60`), transformando `16x16` no tamanho padrão automático quando a High OAM está zerada e reservando `32x32` para futuros chefes. Expandimos o DMA da VRAM para `#\$2000` bytes e estruturamos o `DrawBigHero` em 4 fileiras verticais de 16 pixels (8 sprites de 16x16), avançando os índices de VRAM de `+2` na horizontal e `+\$20` a cada nova fileira vertical, alternando a fileira dos pés conforme o `Anim_Frame`.

Em jogos *Beat 'em Up*, configurar `OBJSEL = #\$60` elimina o uso de blocos 8x8, simplifica a High OAM e garante que personagens compostos por grades 16x16 se montem nativamente sem cálculos extras de bits.