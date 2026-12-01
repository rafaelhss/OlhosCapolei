---
layout: post
title: "SNES BG Mode 1: Organização de VRAM, Tilemaps 64x32 e Efeito Parallax"
date: 2026-11-13
categories: snes 65816
---

Para implementar cenários de Beat 'em Up com rolagem lateral e profundidade no projeto OlhosCapolei, precisávamos ativar planos de fundo sem colidir com os gráficos dos sprites já alocados na metade inferior da VRAM (`$0000` a `$1FFF`) e das paletas na CGRAM (`$80`).

No hardware da PPU do SNES, o BG Mode 1 (`$01` em `BGMODE` `$2105`) oferece duas camadas de 16 cores (4bpp, 32 bytes por tile) e uma camada extra de 4 cores. Além disso, para rolar o cenário continuamente na horizontal sem falhas nas bordas, os tilemaps precisam ser configurados com tamanho `64x32` tiles (512 pixels), que na VRAM são divididos em duas telas adjacentes de `32x32` (ex: `$4000` e `$4400` para o BG1; `$4800` e `$4C00` para o BG2). O efeito de profundidade (parallax) ocorre atualizando os registradores independentes de scroll horizontal (`BG1HOFS` `$210D` e `BG2HOFS` `$210F`) com velocidades diferentes durante o V-Blank (`NMIHandler`), lembrando que ambos exigem duas escritas consecutivas de 8-bit (byte baixo e depois byte alto).

```65816
; Atualização de Scroll e Parallax no NMIHandler (BG1 = 1x, BG2 = 0.5x)
sep #$20
lda Camera_X            ; Byte baixo do BG1 (Chão)
sta BG1HOFS
lda Camera_X + 1        ; Byte alto do BG1
sta BG1HOFS

rep #$20                ; A em 16-bit para dividir Camera_X por 2
lda Camera_X
lsr                     ; Shift right divide a velocidade por 2
sep #$20
sta BG2HOFS             ; Byte baixo do BG2 (Prédios ao fundo)
xba
sta BG2HOFS             ; Byte alto do BG2
```

Alocamos o tileset de BG em `$2000` (`BG12NBA = #$22`), os tilemaps em `$4000` (`BG1SC = #$41`) e `$4800` (`BG2SC = #$49`), carregamos as paletas de BG a partir do índice `$00` da CGRAM usando endereçamento longo (`lda f:Test_BG_Palettes, x`) e ativamos `OBJ + BG1 + BG2` em `TM` (`#$13`).

Regra de ouro: no `NMIHandler`, sempre salve e restaure os flags do processador com `php` e `plp` antes do `rti` para evitar que mudanças de largura do acumulador (`sep #$20` / `rep #$20`) corrompam cálculos em andamento no loop principal.