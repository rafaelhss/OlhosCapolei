---
layout: post
title: "Corrigindo Corte de Animação no Encadeamento de Combos"
date: 2026-10-31
categories: snes 65816
---

Durante a implementação da rotina `ProcessMeleeAttack`, identificamos um bug visual grave: ao emendar um golpe no outro dentro da janela de buffer, a animação da arma sofria um corte brusco, voltando instantaneamente para a pose inicial no meio da transição do ataque anterior.

A causa raiz era a instrução `stz a:WeaponStruct::Melee_Frame, y` posicionada no bloco compartilhado `@AplicarMetricasGolpe`. Como esse bloco era executado tanto no início do combo quanto nas emendas subsequentes, o frame visual era zerado a cada novo input válido, interrompendo a cadência controlada pelo `UpdateProjectiles`.

```65816
@IniciarNovoCombo:
        lda #1
        sta a:WeaponStruct::Combo_Step, y
        stz a:WeaponStruct::Melee_Frame, y ; Zera apenas no golpe inicial
        bra @AplicarMetricasGolpe

@TestarJanelaCombo:
        ; Avanca Combo_Step sem zerar Melee_Frame
```

Isolamos a instrução `stz a:WeaponStruct::Melee_Frame, y` estritamente dentro da branch `@IniciarNovoCombo`. Nas emendas de combo (`@TestarJanelaCombo`), apenas atualizamos o `Combo_Step` e recarregamos o `Melee_Timer`, deixando o `UpdateProjectiles` conduzir a transição de frames naturalmente no ciclo seguinte.

Ao encadear estados de animação em máquinas de estado no 65816, reinicie contadores visuais apenas na transição a partir do estado neutro, nunca durante cancelamentos ativos.