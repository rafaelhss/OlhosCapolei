---
layout: post
title: "Correção de Underflow no Anim_Timer e Filtro de Colisão no Pre-Spawn"
date: 2026-11-26
categories: snes 65816
---

Após implementar o pulo da rachadura, surgiram dois comportamentos indesejados: o inimigo perseguia o jogador deslizando sem mover as pernas por cerca de 4 segundos após pousar, e o tiro principal (`Bullet`) conseguia atingir inimigos escondidos dentro da rachadura ou já mortos.

O deslizamento ocorria porque `Anim_Timer` estava zerado no momento do pouso; na primeira chamada de `UpdateWalkAnimation`, a subtração `0 - 1` gerava um underflow para `$FF` (255 frames), congelando o frame da caminhada até o contador dar a volta. Já nas colisões, `ApplyBulletCollisions` não filtrava estados inativos ou em transição (`State >= STATE_DYING`), testando AABB contra hurtboxes congeladas.

```65816
; No pouso (UpdateSpawningState):
lda #STATE_WALKING
sta a:MeleeCrabStruct::State, y
lda #WALK_ANIM_SPEED
sta a:MeleeCrabStruct::Anim_Timer, y
```

Inicializamos `Anim_Timer` com `WALK_ANIM_SPEED` tanto no setup de spawn quanto no pouso em `UpdateSpawningState`, e adicionamos a verificação `cmp #STATE_DYING` / `bcs @NoCollision` no início de `ApplyBulletCollisions` (e ocultamos a barra de HP em `STATE_PRE_SPAWN`), protegendo os estados `STATE_DYING` (6), `STATE_DEAD` (7), `STATE_SPAWNING` (8) e `STATE_PRE_SPAWN` (9).