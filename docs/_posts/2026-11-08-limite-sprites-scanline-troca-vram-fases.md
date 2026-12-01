---
layout: post
title: "Limite de Sprites por Scanline e Troca de Gráficos na VRAM entre Fases"
date: 2026-11-08
categories: snes 65816
---

Com o aumento do elenco de inimigos, os bancos gráficos disponíveis nas duas telas do YY-CHR chegaram perto do limite, levantando a dúvida sobre a necessidade de implementar *VRAM Streaming* em tempo real e sobre o impacto dos cenários no limite de desenho por linha da tela.

No hardware do SNES (PPU), o limite horizontal é de 34 tiles de 8x8 pixels (272 pixels) por scanline, mas essa restrição aplica-se exclusivamente aos sprites (OAM), sem que as camadas de background entrem nessa contagem. Já o streaming contínuo via DMA durante o V-Blank exige gerenciamento complexo de filas e janelas curtas de transferência, algo desnecessário quando os conjuntos de inimigos mudam apenas de uma fase para outra.

```65816
        lda #$8F                        ; Ativa Forced Blank antes do DMA
        sta INIDISP                     ; [$2100]
        tsx
        pea $1000                       ; Offset de destino na VRAM
        lda (RomSrcPointer, S)          ; Ponteiro dos gráficos da nova fase
        pha
        rep #$20
        lda #$2000                      ; Transfere 8 KB via LoadVRAM
```

A arquitetura definida mantém os gráficos do herói fixos no offset `\$0000` da VRAM e cria uma sub-rotina (`LoadStageGraphics`) acionada apenas nas transições de fase. Ela ativa o *Forced Blank* (`\$8F` em `INIDISP`), sobrescreve o banco dos inimigos no offset `\$1000` via DMA com o novo bloco `.incbin` da ROM e reativa a tela.