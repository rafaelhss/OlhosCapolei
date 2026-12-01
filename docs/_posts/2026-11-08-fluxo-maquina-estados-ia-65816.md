---
layout: post
title: "Corrigindo Loop de Estados na IA de Inimigos em Assembly 65816"
date: 2026-11-08
categories: snes 65816
---

Durante o desenvolvimento da inteligência artificial do inimigo `VaderCrab`, surgiu um bug onde ele perseguia o herói normalmente, mas ao chegar na distância de ataque, ficava parado no lugar apenas alternando os frames das pernas sem nunca executar o golpe.

A causa raiz estava no encadeamento de desvios da rotina orquestradora `MoveVaderCrab` e na ordem de execução em relação à física (`ApplyEnemyPhysics`). Quando a física detectava a proximidade e alterava o estado para `STATE_PREPARING`, o fluxo do frame seguinte possuía desvios condicionais mal posicionados (como o `bra @AvaliaEstados` após o rastreamento de direção) que pulavam a chamada de `UpdatePreparingState`, impedindo o timer de preparo de avançar e permitindo que a rotina de movimentação sobrescrevesse o estado de volta para `STATE_WALKING`.

```65816
@ExecutaMaquinadeEstados:
        lda a:VaderCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @CheckPreparing
        jsr UpdateAttackingState
        bra @ApplyMovement

@CheckPreparing:
        cmp #STATE_PREPARING
        bne @CheckResting
        jsr UpdatePreparingState
        bra @ApplyMovement
```

Para resolver o problema, reestruturamos a primeira metade da procedure `MoveVaderCrab` em um fluxo estritamente linear e mutuamente exclusivo antes de qualquer chamada de física. Garantimos que o desvio após o ajuste de direção (`Facing`) apontasse diretamente para o início da validação da máquina de estados (`@ExecutaMaquinadeEstados`) e mantivemos o bloqueio em `@ApplyMovement` para pular `ApplyEnemyPhysics` sempre que o estado fosse `STATE_PREPARING`, `STATE_ATACKING` ou `STATE_RESTING`.

Regra de ouro: em máquinas de estado escritas em Assembly 65816, valide e atualize os timers de estado antes de executar rotinas de física ou movimentação, evitando desvios relativos que possam saltar etapas críticas de atualização no mesmo frame.