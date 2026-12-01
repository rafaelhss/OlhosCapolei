---
layout: post
title: "Diretor de Fases (Stage Director) e Pre-Spawn de Inimigos em Beat 'em Up"
date: 2026-11-26
categories: snes 65816
---

Para fazer os inimigos brotarem de rachaduras no chão antes mesmo de o jogador chegar ao ponto exato, o modelo anterior de inicializar inimigos fixos na WRAM precisava evoluir para uma estrutura escalável de fases. O objetivo era manter a rachadura visível com o olho piscando (`STATE_PRE_SPAWN`) e disparar um salto parabólico (`STATE_SPAWNING`) antes de o inimigo iniciar a perseguição normal.

Em jogos Beat 'em Up de 16-bit, a fase é modelada como uma tabela linear na ROM ordenada pela posição `X` da câmera (`Trigger_Cam_X`). Um ponteiro na WRAM (`Stage_Script_Ptr`) acompanha o evento atual e aloca dinamicamente os slots de inimigos que estejam livres (`STATE_DEAD`), reciclando a memória após cada abate e eliminando respawns estáticos.

```65816
Stage1_Script:
    ; Trigger_Cam_X, Spawn_World_X, Spawn_World_Y, Enemy_Type, Attack_Sector, Spawn_Delay
    .word 0, 180
    .byte 130, ENEMY_TYPE_RAPA, $00, 0
    .word $FFFF
```

Implementamos a rotina `UpdateStageDirector` para ler entradas de 8 bytes da tabela conforme `Camera_X` avança, hidratando os slots `VaderCrab`, `DengueCrab` e `RapaNuiCrab` em `STATE_PRE_SPAWN`. Na máquina de estados do inimigo (`MeleeCrab.s`), `UpdatePreSpawnState` alterna os frames do olho na rachadura até o timer ou a proximidade do herói disparar `UpdateSpawningState`, que aplica impulso vertical negativo e gravidade até o pouso em `Base_Ground_Y`.