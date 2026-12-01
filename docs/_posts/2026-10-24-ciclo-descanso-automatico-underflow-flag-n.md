---
layout: post
title: "Alternando Estados de IA a Cada 128 Frames com Underflow e Flag N"
date: 2026-10-24
categories: snes 65816
---

Queríamos fazer com que os inimigos (`VaderCrab` e `PennyCrab`) alternassem periodicamente entre perseguir o jogador e descansar por um tempo, sem gastar ciclos de CPU carregando registradores ou fazendo múltiplas comparações (`CMP`) a cada frame.

Um byte na memória armazena valores de `0` a `255` (`$00` a `$FF`). Ao decrementar (`DEC`) um byte continuamente, quando ele passa de `00` para `FF`, ocorre um *underflow* modular. A instrução `DEC` atualiza automaticamente a *Negative Flag* (`N`), que reflete o estado do Bit 7: de `255` a `128` o Bit 7 é `1` (`N=1`, negativo), e de `127` a `0` o Bit 7 é `0` (`N=0`, positivo).

```65816
WalkFrameUpdate:
    dec PennyCrab + PennyCrabStruct::Resting_Timer
    bmi ContinueWalkFrameUpdate     ; N=1 (255 a 128): anda por 128 frames
    brl RestFrameUpdate            ; N=0 (127 a 0): descansa por 128 frames
```

Decrementamos a variável `Resting_Timer` diretamente na RAM no início da atualização de movimento e testamos a *Negative Flag* imediatamente com `BMI`. Enquanto o timer estiver na metade superior do byte, o inimigo executa a caminhada; quando cruza para `127`, ele desvia para `RestFrameUpdate`, onde decrementos extras dosam a duração exata do repouso.

Usar `DEC` combinado com `BMI`/`BPL` cria um temporizador cíclico de 128 frames usando apenas 1 byte de RAM e zero comparações extras.