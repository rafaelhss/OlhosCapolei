---
layout: post
title: "Calibração de Gatilho de Ataque e Assimetria de Âncoras no SNES"
date: 2026-11-08
categories: snes 65816
---

Os inimigos apresentavam falhas opostas no engajamento de combate: inicialmente atacavam o vazio a cerca de 64 pixels de distância do jogador e, após ajustes na constante de alcance, passaram a apenas cercar o herói sem nunca disparar o estado de preparação de golpe.

O primeiro problema ocorria porque a distância do ataque estava sendo medida em relação às coordenadas do setor de cerco (`DP_TEMP_04`) em vez da posição real do `BigHero`. O segundo problema decorria da âncora `X_Pos` ficar no canto esquerdo de sprites largos (48 pixels), criando uma assimetria física: vindo da esquerda, a garra alcança o jogador com uma distância maior entre âncoras do que vindo da direita.

```65816
        lda a:VaderCrabStruct::X_Pos, y
        sec
        sbc BigHero + BigHeroStruct::X_Pos
        bcs @InimigoNaDireita
@InimigoNaEsquerda:
        eor #$FF
        clc
        adc #1
        cmp #42                         ; Alcance compensado para largura de 48px
        bra @AvaliaXGatilho
@InimigoNaDireita:
        cmp #28                         ; Alcance direto pela direita
```

Para resolver, desacoplamos a perseguição (que usa os setores) do gatilho de ataque (que mede a distância absoluta direta contra `BigHero`), posicionamos a checagem de ataque com prioridade antes da evasão de corpos e aplicamos limiares horizontais distintos conforme o lado de aproximação (`42` pixels pela esquerda e `28` pela direita).