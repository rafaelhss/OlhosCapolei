---
layout: post
title: "Calculando Distância Absoluta com Complemento de Dois no 65816"
date: 2026-11-08
categories: snes 65816
---

Para decidir quando o inimigo deveria parar de perseguir o herói e iniciar o ataque, precisávamos medir a distância horizontal e vertical entre ambos independentemente de o inimigo estar à esquerda, à direita, acima ou abaixo do jogador. Além disso, havia a dúvida sobre o motivo de centralizar apenas o ponto de origem do inimigo (`adc #16`) e não o do herói.

O processador 65816 não possui uma instrução nativa de valor absoluto (`abs`). Na instrução de subtração (`SBC`), a flag de Carry funciona como indicador de sinal: ela permanece ativa (`Set`) se o resultado for zero ou positivo, e é limpa (`Clear`) se houver estouro negativo. Além disso, centralizar apenas o inimigo economiza ciclos preciosos de CPU a 60 FPS, compensando o raio do herói diretamente na constante `ENEMY_ATTACK_DISTANCE`.

```65816
        lda a:VaderCrabStruct::X_Pos, y
        clc
        adc #16                          ; Centraliza o ponto do inimigo
        sec
        sbc BigHero + BigHeroStruct::X_Pos
        bcs @CalcAbsX                    ; Se Carry=1, resultado já é positivo
        eor #$FF                         ; Inverte os bits (Complemento de Dois)
        clc
        adc #1                           ; Soma 1 para obter o módulo positivo
```

Usamos o desvio `bcs` logo após a subtração para pular a conversão quando o resultado já é positivo. Quando dá negativo, aplicamos `eor #$FF` seguido de `adc #1` (complemento de dois) para converter o número negativo em uma distância positiva limpa para comparação.