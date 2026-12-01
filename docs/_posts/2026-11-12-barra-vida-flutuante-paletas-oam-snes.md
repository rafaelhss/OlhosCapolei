---
layout: post
title: "Barra de Vida Flutuante com 1 Sprite na VRAM e Troca de Paletas OAM"
date: 2026-11-12
categories: snes 65816
---

Ao planejar a exibição das 4 vidas dos inimigos no estilo Beat 'em Up, surgiu a necessidade de criar barras de HP flutuantes sobre cada personagem sem estourar o limite de 128 sprites da OAM nem o limite de 34 tiles de 8x8 por linha horizontal (scanline) da PPU do SNES.

Em vez de alocar vários tiles diferentes na VRAM para cada estado da barra ou usar múltiplos sprites lado a lado, aproveitamos os 3 bits de seleção de paleta (`0000PPP0`) presentes no byte de atributos da OAM. Como a PPU do SNES oferece 8 paletas exclusivas para sprites (paletas 0 a 7), cada uma das quatro bolinhas desenhadas no mesmo sprite 16x16 recebeu um índice de cor distinto (índices 2, 3, 4 e 5) para representar seu interior, além do índice 1 para o contorno.

```65816
; Converte o valor do HP (0 a 4) diretamente nos bits de paleta da OAM
lda a:MeleeCrabStruct::HP, y    ; Lê HP atual (0 a 4)
asl                             ; Desloca 1 bit à esquerda (alinha em 0000PPP0)
ora #%00110000                  ; Define prioridade máxima (bits 4-5 = 11)
sta OAMMIRROR, x                ; Grava no byte de atributos do sprite
```

Configuramos 5 paletas na CGRAM variando as cores desses 4 índices entre verde e vermelho conforme a quantidade de vida (da Paleta 4 com todas verdes até a Paleta 0 com todas vermelhas). No código de renderização, basta multiplicar o HP por 2 com `asl` e aplicar a máscara de prioridade para alterar as cores da barra instantaneamente, gastando apenas 1 sprite na VRAM e zero troca de `Tile_ID`.