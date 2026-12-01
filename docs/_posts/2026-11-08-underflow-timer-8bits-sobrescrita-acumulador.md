---
layout: post
title: "Underflow de Timer em 8 Bits Causado por Sobrescrita do Acumulador"
date: 2026-11-08
categories: snes 65816
---

Ao tentar reduzir ou zerar o tempo de descanso do inimigo após o ataque (`Resting_Timer`), o personagem passou a ficar travado parado por mais de 3 segundos (cerca de 255 frames) independentemente do valor configurado na soma.

Uma instrução `lda #$00` esquecida logo antes de gravar o timer na RAM apagava o resultado do cálculo aleatório e forçava o valor `0` na memória. No frame seguinte, ao decrementar esse zero em modo de 8 bits (`sec` / `sbc #1`), ocorria um estouro negativo (*underflow*): `0 - 1` resultava em `$FF` (255), fazendo o teste `bpl` interpretar o valor como positivo por longos ciclos antes de voltar a ficar negativo.

```65816
        jsr rand                        ; Gera número aleatório em A
        and #$03                        ; Limita variação entre 0 e 3 frames
        clc
        adc #5                          ; Soma tempo base mínimo (sem lda #$00 depois!)
        sta a:VaderCrabStruct::Resting_Timer, y
```
Removemos a instrução lda #$00 intrusa e garantimos uma soma base mínima positiva (adc #5 combinada com a máscara and #$03). Dessa forma, o timer nunca inicia zerado e evita o estouro para 255 frames durante a contagem regressiva.