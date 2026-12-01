---
layout: post
title: "Trava de Movimentação Estilo Arcade e Integridade de Pipeline no Ataque"
date: 2026-11-01
categories: snes 65816
---

Permitir que o herói andasse enquanto executava o combo fazia a arma descolar da mão quando o arraste era bloqueado, enquanto abortar a rotina de movimento com `RTS` no meio do frame causava vazamentos de estado nos registradores e congelamentos temporais.

Em um beat 'em up clássico, o personagem deve travar os pés no chão ao atacar, mas o pipeline de atualização do frame precisa manter a integridade dos registradores de status (`P`), zerar flags residuais de velocidade (`z:$02`, `HOR_SPEED`, `VER_SPEED`) e impedir re-entradas no gatilho de ataque enquanto o `Melee_Timer` ainda estiver rodando.

```65816
        ; Trava de movimento e bloqueio de re-entrada enquanto o combo está ativo
        lda a:WeaponStruct::Melee_Timer, y
        beq Hero_Movement_Allowed
        stz HOR_SPEED
        stz VER_SPEED
        jmp CheckPickupButton
```

Implementamos um filtro no início de `MoveBigHero` que verifica se `Melee_Timer` é maior que zero; caso positivo, as velocidades são zeradas e a leitura do D-Pad é ignorada, mantendo o herói firme no chão enquanto o avanço cinético da tabela de combos atua. Também garantimos que `ProcessMeleeAttack` aborte imediatamente se `Melee_Timer` não for zero, evitando resets contínuos do contador.

Regra de ouro: bloqueie o input de movimento e de novos ataques enquanto o timer do golpe estiver ativo, mas nunca altere tamanhos de registradores (`rep`/`sep`) dentro de sub-rotinas sem restaurá-los antes de retornar.