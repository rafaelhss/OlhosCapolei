---
layout: post
title: "Sincronizando timers da IA e impedindo cancelamento de animação pelo knockback"
date: 2026-11-03
categories: snes 65816
---

A animação de ataque do `VaderCrab` apresentava comportamento errático: o Frame 1 (garra esticada) apenas piscava na tela e a IA parecia golpear ou preparar duas vezes seguidas.

Havia três falhas de sincronização: os timers residuais dos estados anteriores não eram zerados nas transições da IA; a duração total do ataque estava desalinhada em relação à velocidade dos frames (`ATTACKING_ANIM_SPEED`); e, no instante em que o knockback empurrava o herói para longe, a rotina `Move` detectava o aumento de distância e revertia o estado do caranguejo para `STATE_WALKING`, cortando o golpe no meio.

```65816
Move:
    lda VaderCrab + VaderCrabStruct::State
    cmp #STATE_ATACKING
    bne @ContinuaFisicaNormal
    jmp Done                    ; Impede a IA de cancelar o golpe ativo
```

Isolamos o estado `STATE_ATACKING` no topo de `Move`, sincronizamos `ATTACKING_DURATION_FRAMES` com a velocidade dos frames, travamos o último frame da animação até o fim do timer e zeramos explicitamente todos os contadores na transição pós-ataque.