---
layout: post
title: "Unificação da Física de Hitstun e Knockback entre Inimigos"
date: 2026-12-10
categories: snes 65816
---

A lógica de decremento de `HurtTimer` e deslizamento horizontal de knockback (`X_Pos` com clamp entre `0` e `WORLD_RIGHT - 48`) estava duplicada em `MeleeCrab.s`, `UpdateDyingState`, `ShooterCrab.s` e `StomperCrab.s`. Qualquer ajuste nos limites de fase ou na velocidade de recuo exigia replicar alterações em múltiplos arquivos.

Em Assembly 65816, podemos compartilhar rotinas de física entre módulos usando um contrato claro de flags no retorno (`Carry` e `Zero`), aproveitando que todos os inimigos compartilham o mesmo layout de struct (`MeleeCrabStruct`) indexado pelo registrador `Y`.

```65816
CheckHurt:
        jsr UpdateEnemyHurtAndKnockback
        bcc @ProcessShooterIA   ; Carry Clear = livre para IA
        bne @Done               ; Z=0 = ainda deslizando em hitstun
        lda #STATE_WALKING      ; Z=1 = HurtTimer zerou neste frame
        sta a:MeleeCrabStruct::State, y
```

Criamos e exportamos `UpdateEnemyHurtAndKnockback` em `MeleeCrab.s`, retornando `Carry Clear` quando `HurtTimer == 0`, `Carry Set` com `Z=0` enquanto desliza em hitstun e `Carry Set` com `Z=1` no frame exato em que `HurtTimer` zera. Reutilizamos a rotina em `MoveMeleeCrab`, `UpdateDyingState`, `MoveShooterCrab` e `MoveStomperCrab`.

Centralizar rotinas de física em um único ponto reduz o tamanho do código em ROM e garante comportamento consistente de colisão com as bordas da fase para todos os arquétipos.

