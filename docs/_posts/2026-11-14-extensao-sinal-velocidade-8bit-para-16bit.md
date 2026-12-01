---
layout: post
title: "Extensão de Sinal de Velocidade 8-Bit para Posição 16-Bit no 65816"
date: 2026-11-14
---

Após converter `X_Pos` para `.word` (16 bits) em `WeaponStruct` e `BulletStruct`, arremessar armas ou atirar projéteis para a esquerda (com `Speed_X` negativa em 8 bits, como `$FC` = `-4`) fazia os objetos voarem para a direita em alta velocidade ou corrompia a leitura ao somar o byte vizinho da struct.

Quando o acumulador está em 16 bits, somar diretamente um campo `.byte` como `Speed_X` lê 2 bytes da memória (invadindo o campo seguinte) e não converte um número negativo de 8 bits (`$80..$FF`) para seu equivalente em complemento de dois de 16 bits (`$FF80..$FFFF`).

```65816
        lda Bullet + BulletStruct::Speed_X
        sta z:DP_TEMP_00        ; Guarda byte baixo com sinal
        bmi @SpeedXNegativa
        stz z:DP_TEMP_00 + 1    ; Positivo: estende com $00
        bra @SomaX16
@SpeedXNegativa:
        lda #$FF
        sta z:DP_TEMP_00 + 1    ; Negativo: estende com $FF
@SomaX16:
        rep #$20
        .a16
        lda Bullet + BulletStruct::X_Pos
        clc
        adc z:DP_TEMP_00
        sta Bullet + BulletStruct::X_Pos
```

Implementamos essa rotina de extensão de sinal usando `DP_TEMP_00` antes da soma em 16 bits em `UpdateProjectiles`, `MoveBullet` e `MoveBullet2`, restaurando a movimentação bidirecional correta tanto para a direita quanto para a esquerda.