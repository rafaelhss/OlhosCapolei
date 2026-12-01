---
layout: post
title: "Controle de Ciclos da IA via Underflow de 8 bits e Negative Flag (N)"
date: 2026-10-24
categories: snes 65816
---

Na máquina de estados dos inimigos VaderCrab e PennyCrab (`STATE_WALKING`, `STATE_PREPARING`, `STATE_ATACKING`, `STATE_RESTING`), precisávamos de um sistema de descanso automatizado e síncrono que dividisse o tempo de decisão em blocos exatos de 128 frames sem sobrecarga de comparações complexas.

Em modo de 8 bits no 65816, qualquer operação aritmética que resulte em um valor entre `$80` (128) e `$FF` (255) ativa automaticamente o Bit 7, ligando a Negative Flag (`N = 1`), enquanto valores entre `$00` (0) e `$7F` (127) mantêm a flag limpa (`N = 0`), inclusive durante o fenômeno de underflow (`$00` decrementado para `$FF`).

```65816
; Decrementa o timer direto na RAM (BSS) usando indexação de 16 bits
dec a:Enemy_Resting_Timer, x

; Divide o ciclo em blocos exatos de 128 frames pela Negative Flag (N)
bmi HandleFirstHalf     ; N=1 ($80-$FF): 128 a 255 frames
bpl HandleSecondHalf    ; N=0 ($00-$7F): 0 a 127 frames
```

Aplicamos o comando `DEC` operando diretamente na variável `Resting_Timer` da struct do inimigo no segmento BSS (com o prefixo `a:` para indexação segura) e utilizamos instruções de desvio condicional baseadas na flag N (`BMI` e `BPL`) para alternar o comportamento da IA entre as metades do ciclo de 128 frames.

Regra de ouro: explorar o comportamento natural do Bit 7 e o underflow de 1 byte permite dividir temporizadores em blocos de 128 frames usando apenas `DEC` e desvios `BMI`/`BPL`, economizando instruções de comparação (`CMP`).