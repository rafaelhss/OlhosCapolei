---
layout: post
title: "Prevenção de Underflow Cíclico em Timers de IA no 65816"
date: 2026-11-08
categories: snes 65816
---

Durante o desenvolvimento da IA dos inimigos (`VaderCrab`), surgiram dois sintomas graves: os inimigos travavam em estado de descanso por cerca de 3 segundos (mesmo com valores baixos sorteados) e, posteriormente, paralisavam diante do herói apenas mexendo as pernas sem conseguir concluir o ciclo de preparação para o ataque.

A causa raiz estava no decremento incondicional de cronômetros de 8 bits (`Resting_Timer` e `Preparing_Anim_Timer`) antes de testar se já estavam zerados. Quando um timer valia `0` e sofria `sbc #1`, ocorria *underflow* para `$FF` (-1). Nos testes que dependiam de sinal (`bpl`) ou de igualdade (`bne`), esse valor negativo girava ciclicamente por até 256 frames antes de zerar ou voltar a ser positivo, travando a máquina de estados e impedindo a transição para o golpe.

```65816
@CheckResting:
        lda a:VaderCrabStruct::State, y
        cmp #STATE_RESTING
        bne @SegueFluxoCaminhada        ; Ignora timer se não estiver descansando

        lda a:VaderCrabStruct::Resting_Timer, y
        beq @RestingFim                ; Testa zero ANTES de subtrair

        sec
        sbc #1
        sta a:VaderCrabStruct::Resting_Timer, y
```

A solução aplicada foi blindar todos os cronômetros testando explicitamente `beq` antes de realizar qualquer subtração, além de restringir a execução da física de movimento (`ApplyEnemyPhysics`) exclusivamente ao estado `STATE_WALKING` e corrigir a máscara do gerador aleatório (`and #$03` + `adc #20`).

Regra de ouro: em timers decrescentes de 8 bits no 65816, sempre valide `beq` antes de executar `sbc #1` para eliminar riscos de wrap-around silencioso para `$FF`.