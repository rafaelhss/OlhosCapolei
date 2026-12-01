---
layout: post
title: "Corrigindo Fall-Through entre Coleta de Arma e Ataque no Game Loop"
date: 2026-11-01
categories: snes 65816
---

Ao pressionar o botão de pegar uma arma no chão (`X_BUTTON`), o protagonista coletava o item e imediatamente o arremessava no mesmo frame, esvaziando o inventário instantaneamente.

O problema ocorria por *fall-through* no fluxo de controle em `BigHero.s`: após concluir a verificação dos slots na rotina `CheckPickupButton`, o código seguia sequencialmente para os blocos de ataque e arremesso sem encerrar o processamento de input daquele frame.

```65816
JumpToPickupDone:
        jmp Hero_NoAttackInput  ; Aborta o frame de ataque se pegou ou dropou item

CheckAttackButton:
        rep #$20
        .a16
        lda JOYTRIGGER1
        and #Y_BUTTON
        beq Hero_NoAttackInput
```

Para resolver, salvamos o `Current_Weapon_ID` antes de testar a coleta nos slots (`WeaponA`, `B` e `C`). Caso o ID mude (indicando coleta ou descarte), o fluxo salta imediatamente para `Hero_NoAttackInput`, isolando a ação do botão de ataque no mesmo frame.