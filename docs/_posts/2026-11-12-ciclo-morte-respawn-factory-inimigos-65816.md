---
layout: post
title: "Ciclo de Vida Completo: Estado Dying, Respawn de 5s e Factory Data-Driven"
date: 2026-11-12
categories: snes 65816
---

Com o sistema de HP funcional, precisávamos fazer os inimigos transitarem por uma animação de morte antes de desaparecerem, impedir que cadáveres recebessem ou causassem dano, ressuscitá-los após 5 segundos e eliminar os blocos repetidos de inicialização no `Init.s`.

Como o SNES NTSC roda a 60 FPS, 5 segundos equivalem a 300 frames — valor que excede o limite de 255 de um contador de 8 bits. Para economizar memória na `MeleeCrabStruct`, reaproveitamos o campo `Resting_Timer` carregado com `150` e decrementamos o contador apenas nos frames pares usando `FrameCounter` (`and #%00000001`). Também isolamos os estados `STATE_DYING` e `STATE_DEAD` com `cmp #STATE_DYING` / `bcs` nas colisões para bloquear interações póstumas.

```65816
; Tabela na ROM e chamada reutilizável para Boot e Respawn (6 bytes por inimigo)
Table_Init_Enemies:
    .byte $20, SCREEN_BOTTOM,        ENEMY_TYPE_VADER,  $00, 4, 0
    .byte $C8, (SCREEN_BOTTOM / 2),  ENEMY_TYPE_DENGUE, $01, 4, 0
    .byte $08, (SCREEN_BOTTOM - 20), ENEMY_TYPE_RAPA,   $02, 4, 0
```

Por fim, encapsulamos toda a inicialização dos atributos na sub-rotina parametrizada `SpawnOrInitMeleeCrab`, alimentada pela `Table_Init_Enemies` na ROM. Essa mesma rotina passou a ser chamada tanto no boot (`Init.s`) quanto no momento em que o timer de 5 segundos expira em `UpdateDeadState`, garantindo que o respawn restaure HP, timers e estados de fábrica sem duplicar código.