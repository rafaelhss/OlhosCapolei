---
layout: post
title: "Comparação de Coordenadas de 16 Bits no 65816: Substituindo CMP + BCC por Subtração com Sinal"
date: 2026-11-13
categories: snes 65816
---

Durante o desenvolvimento da inteligência artificial dos inimigos (`MeleeCrab.s`), enfrentamos um comportamento onde os inimigos aparentavam nunca caminhar para a direita em direção ao alvo (`Target_Attack_X`), mantendo a animação de caminhada ativa sem avançar na direção esperada. Ao depurar a rotina de movimento horizontal, percebemos que o fluxo de decisão dependia de uma comparação sem sinal usando `CMP` seguido de `BCC @WalkRight`.

No processador 65816 do SNES, não existem instruções nativas como "desvie se menor" ou "desvie se maior". O `CMP` realiza internamente uma subtração sem salvar o resultado e altera a flag `Carry` (`C = 0` quando `X_Pos < Target_Attack_X`, e `C = 1` quando `X_Pos >= Target_Attack_X`). Embora funcional quando o acumulador está garantidamente em 16 bits (`.a16`), essa abordagem torna o código menos legível, depende da lógica invertida do `Carry` e faz o caso de igualdade (`X_Pos == Target_Attack_X`) cair diretamente no fluxo de caminhada para a esquerda (`@WalkLeft`).

```65816
        rep #$20                            ; Garante acumulador em 16 bits
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc a:MeleeCrabStruct::Target_Attack_X, y
        beq @ChegouNoX                      ; Diferença zero: já está alinhado no X
        bmi @WalkRight                      ; Resultado negativo (X_Pos < Target): anda p/ direita
        bra @WalkLeft                       ; Resultado positivo (X_Pos > Target): anda p/ esquerda
```

Para resolver o problema e tornar a lógica explícita, substituímos o par `CMP` + `BCC` por uma subtração direta (`SEC` + `SBC`) em modo de 16 bits (`.a16`), testando as flags `Zero` (`BEQ`) e `Negative` (`BMI`). Dessa forma, tratamos separadamente os casos de alinhamento exato, deslocamento para a direita (diferença negativa) e deslocamento para a esquerda (diferença positiva).

Regra de ouro: ao comparar posições de mundo de 16 bits no 65816, prefira a subtração explícita `SEC` + `SBC` com `BEQ` e `BMI` (desde que a distância seja inferior a 32.767 pixels) e garanta sempre `rep #$20` (`.a16`) antes da operação para evitar truncamento no byte baixo.