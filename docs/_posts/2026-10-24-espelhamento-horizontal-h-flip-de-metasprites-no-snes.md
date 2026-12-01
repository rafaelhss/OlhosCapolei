---
layout: post
title: "Inversão Horizontal (H-Flip) de Meta-Sprites Compostos no SNES"
date: 2026-10-24
categories: snes 65816
---

Ao tentar fazer o PennyCrab olhar para a esquerda ou para a direita durante a perseguição, apenas ligar o bit de espelhamento horizontal nos atributos da OAM fazia com que os blocos de 16x16 do personagem ficassem montados de forma invertida e "despedaçada" na tela.

O hardware de vídeo do SNES espelha os pixels internamente dentro de cada bloco individual de 16x16, mas não altera a coordenada X onde cada bloco é ancorado na tela. Em um meta-sprite largo de 64 pixels (4 colunas de 16px nos offsets `0, 16, 32, 48`), a ordem das colunas precisa ser invertida matematicamente quando o personagem vira de lado.

```65816
; Inversão de colunas para meta-sprite de 64px (48 - Offset_X)
lda #48
sec
sbc PennyCrab_Layout, Y         ; Inverte 0, 16, 32, 48 para 48, 32, 16, 0
clc
adc PennyCrab + PennyCrabStruct::X_Pos
sta OAMMIRROR, X
; ... nos atributos do sprite:
ora #%01000000                  ; Liga o Bit 6 (H-Flip nativo da PPU)
```

Na rotina de desenho, verificamos a variável `Facing` da estrutura do inimigo. Quando o personagem olha para o lado invertido, subtraímos o offset X original da tabela de layout do valor `#48` (`Largura Total - 16`) antes de somar a posição global `X_Pos`, e aplicamos `ora #%01000000` no quarto byte da OAM para ativar o H-Flip de hardware.