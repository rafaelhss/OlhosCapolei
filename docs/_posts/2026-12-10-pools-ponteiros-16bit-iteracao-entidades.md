---
layout: post
title: "Centralização de Pools de Ponteiros 16-bit e Preservação de Registradores"
date: 2026-12-10
categories: snes 65816
---

O projeto possuía blocos repetitivos para iterar manualmente sobre `WeaponA..WeaponE`, `Bullet/Bullet2`, `EnemyBullet1/2` e os slots de inimigos em `Main.s`, `BigHero.s`, `Stage.s`, `EnemyAI.s`, `EnemyBullets.s` e `Collision.s`. Durante a refatoração para loops baseados em tabelas de ponteiros (`Weapon_Pool`, `Bullet_Pool`, `EnemyBullet_Pool` e `Stage_Enemy_Pool`), ocorreram dois erros clássicos de registrador: um `plx` que sobrescrevia o ponteiro recém-carregado em `X` no `Stage.s` e o carregamento de ponteiro em `Y` (`tay`) quando sub-rotinas como `UpdateSingleBalloon` e `@CheckSingleBalloon` esperavam o endereço da struct em `X` (`tax`).

Na CPU 65816, o índice de uma tabela de ponteiros de 16 bits avança de 2 em 2 bytes (`inx; inx`), e esse mesmo registrador de índice frequentemente precisa ser salvo na pilha (`phx`/`plx`) enquanto o registrador é usado para indexar a struct alvo (`lda a:Struct::Campo, x`). Se `plx` for executado antes de carregar o ponteiro em `X` (ou se o ponteiro for transferido para `Y` em vez de `X`), a rotina subsequente lê endereços inválidos na Zero Page (`$0000`/`$0002`).

```65816
        phx
        rep #$20
        .a16
        lda a:EnemyBullet_Pool, x
        tax                     ; Transfere para X (registrador esperado pela rotina)
        sep #$20
        .a8
        jsr UpdateSingleBalloon
        plx
```

Consolidamos `Weapon_Pool` em `Weapon2.s`, `Bullet_Pool` em `Bullet.s`, `EnemyBullet_Pool` em `EnemyBullets.s` e `Stage_Enemy_Pool` em `Stage.s`, além de centralizar `WEAPON_POOL_COUNT` e `BULLET_POOL_COUNT` em `GameConstants.inc` e unificar `ProcessFireAttack` sobre `Bullet_Pool`. Também corrigimos as transferências para `tax` e o recarregamento de `ldx z:DP_TEMP_00` após `plx`.

Sempre valide qual registrador de índice (`X` ou `Y`) a sub-rotina chamada espera receber e restaure o ponteiro da struct somente depois de desempilhar o contador do loop.

