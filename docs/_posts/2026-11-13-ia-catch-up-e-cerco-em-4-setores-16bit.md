---
layout: post
title: "IA de Catch-Up Fora da Tela e Cerco em 4 Setores no Espaço 16-bit"
date: 2026-11-13
categories: snes 65816
---

Com a câmera bidirecional permitindo que o jogador fugisse para frente deixando inimigos para trás, os caranguejos precisavam perseguir o herói fora da tela (catch-up) sem perder a formação de combate. Durante a transição para 16 bits, surgiram dois problemas: inimigos oscilando e tremendo na frente do herói quando o lado alvo invertia dinamicamente, e todos os inimigos se empilhando no mesmo eixo Y.

Na arquitetura 65816, comparações e subtrações em 8 bits entre o inimigo e o herói falham assim que o deslocamento ultrapassa 255 pixels, pois o byte baixo sofre wrap-around e engana a detecção de proximidade e evasão de corpo (`HandleBodyEvasion`). Além disso, inverter o lado do alvo dinamicamente ao cruzar o centro do herói criava um ciclo de oscilação, enquanto omitir o escalonamento vertical do `Attack_Sector` fazia todos convergirem para a mesma coordenada Y.

```65816
; Catch-Up: acelera o inimigo quando está fora da tela (> 180px do herói)
rep #$20
.a16
lda z:DP_HERO_CENTER_X
sec
sbc a:MeleeCrabStruct::X_Pos, y
bpl @CheckDist
eor #$FFFF                      ; Valor absoluto da distância 16-bit
inc a
@CheckDist:
cmp #180                        ; Distância maior que a área visível?
bcs @SkipSlowdown               ; Ignora limitador de FrameCounter e corre!
```

Consolidamos a `UpdateTargetSector` usando comparação explícita nos 4 valores fixos de `Attack_Sector` (`0` = Superior Direito, `1` = Superior Esquerdo, `2` = Inferior Direito e `3` = Inferior Esquerdo), calculando `Target_Attack_X` em 16 bits e escalonando `Target_Attack_Y` dentro dos limites da rua (`96..159`). Na `HandleNormalPhysics`, adicionamos o teste de distância absoluta em 16 bits para pular o divisor de `FrameCounter` quando o inimigo fica para trás, dobrando sua velocidade de perseguição até reentrar na câmera.