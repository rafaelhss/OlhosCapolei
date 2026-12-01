---
layout: post
title: "Manipulação de Valores Negativos, Teste de Sinal e Complemento de 2 no 65816"
date: 2026-11-04
categories: snes 65816
---

Ao implementar a física de arremesso de projéteis e o espelhamento direcional de balas (`DrawBullet`), precisamos carregar velocidades negativas, testar a direção do movimento e inverter vetores de velocidade durante ricochetes. Em um dos testes, o projétil ficava travado olhando sempre para a esquerda devido à leitura indexada indevida (`lda Bullet + BulletStruct::Speed_X, y`) sobre uma estrutura fixa que não utilizava `Y`, lendo lixo de memória com o bit de sinal ativo.

O processador 65816 representa números negativos utilizando Complemento de 2, onde o bit mais significativo (Bit 7 em modo 8-bit) indica o sinal. Toda instrução de carga ou operação aritmética atualiza automaticamente a Flag de Negativo (`N`) no registrador de status, permitindo desvios condicionais imediatos sem comparações extras.

```65816
        ; Teste de sinal em leitura absoluta (sem indexação indevida)
        lda Bullet + BulletStruct::Speed_X
        bmi @IndoParaEsquerda           ; Desvia se Bit 7 estiver ativo (< 0)

        ; Inversão de sinal (Complemento de 2) para ricochete
        lda a:WeaponStruct::Speed_X, y
        eor #$FF                        ; Inverte todos os bits
        clc
        adc #$01                        ; Soma 1 para obter o valor negativado
        sta a:WeaponStruct::Speed_X, y
```

Para carregar valores negativos diretamente, utilizamos o formato hexadecimal correspondente (como `lda #$FF` para `-1` em 8-bit) ou a diretiva `<(-1)` no ca65. Para inverter o sinal de uma velocidade em tempo de execução, aplicamos `eor #$FF` seguido de `clc` e `adc #$01`, e corrigimos a leitura da bala removendo a indexação `, y` para testar o sinal legitimamente via `bmi`.