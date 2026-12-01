---
layout: post
title: "Respawn Dinâmico de Inimigos com Gerador Pseudoaleatório LFSR"
date: 2026-11-12
categories: snes 65816
---

Para reviver inimigos derrotados (`HP == 0`) durante a partida sem fazê-los reaparecer sempre no mesmo ponto fixo da tela ou fora da área caminhável do chão, era necessário integrar o gerador de números aleatórios (`rand`) à rotina `RespawnEnemy`.

A rotina `rand` do projeto utiliza um algoritmo LFSR de 16 bits com polinômio `$B400` que retorna um byte pseudoaleatório em `A` (modo 8-bit) preservando os registradores de índice `X` e `Y`. Isso permite realizar múltiplas chamadas a `jsr rand` sem perder o ponteiro da struct do inimigo armazenado em `Y`.

```65816
        jsr rand                        ; Retorna byte aleatório em A (.a8)
        and #$01                        ; Bit 0 decide entre borda esquerda ($08) ou direita ($F0)
        beq @NasceEsquerda

        jsr rand                        ; Novo byte aleatório para o eixo Y
        and #$3F                        ; Limita o deslocamento entre 0 e 63
        clc
        adc #(SCREEN_BOTTOM - 64)       ; Mantém o spawn dentro da faixa válida do chão
        sta a:MeleeCrabStruct::Y_Pos, y
```

Integramos `jsr rand` dentro de `RespawnEnemy` após verificar `HP == 0`: o primeiro sorteio usa máscara `and #\$01` para alternar `X_Pos` entre `\(08` e `\)F0`, e o segundo usa `and #\$3F` somado a `(SCREEN_BOTTOM - 64)` para manter `Y_Pos` restrito ao chão antes de chamar `SetupDefaultMeleeStats`.