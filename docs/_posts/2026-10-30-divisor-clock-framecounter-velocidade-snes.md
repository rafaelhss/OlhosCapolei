---
layout: post
title: "Controlando velocidade sub-pixel com divisor de clock via FrameCounter"
date: 2026-10-30
categories: snes 65816
---

Rodando a 60Hz síncronos no NMI do SNES, mover o `BigHero` ou o `VaderCrab` a 1 pixel por frame fazia os personagens cruzarem a tela inteira de 256 pixels em pouco mais de 4 segundos, resultando em uma jogabilidade rápida demais para o estilo Beat 'em Up.

Sem o uso de matemática de ponto fixo de 16 bits para sub-pixels, o menor deslocamento inteiro possível por frame é 1 pixel. Além disso, aplicar o filtro de velocidade no início da rotina de IA do inimigo falhava porque os desvios internos (`brl Move`) pulavam a checagem.

```65816
; No NMIHandler:
inc FrameCounter                    ; Incrementa a cada V-Blank (60Hz)

; Na barreira de física (Move:) do inimigo e caminhada do herói:
lda FrameCounter
and #%00000001                      ; Filtra o bit 0 (frames pares/ímpares)
beq @ProcessFisica                  ; Executa movimento apenas em frames pares (0.5px/frame)
brl Done
```

Implementamos um contador global `FrameCounter` incrementado dentro do `NMIHandler`. Usando máscaras de bits (`and #%00000001` para 0.5 px/frame ou `and #(WALK_ANIM_SPEED - 1)` para cadenciar a troca de `Anim_Frame` das pernas), criamos um divisor de clock posicionado exatamente na entrada da atualização física (`Move:`), suavizando o ritmo do jogo sem quebrar os timers de animação.