---
layout: post
title: "Arquitetura de slots de armas parametrizados via registrador Y no 65816"
date: 2026-10-30
categories: snes 65816
---

Ao expandir o sistema de armas de um único objeto (`WeaponA`) para múltiplos slots flexíveis (`WeaponA`, `WeaponB` e `WeaponC`) capazes de assumir qualquer tipo de item, surgiram bugs de coleta fantasma, spawn de sprites de lixo na tela ao atacar desarmado e erros de compilação ao tentar zerar a WRAM.

Esses problemas tinham três causas técnicas:
1. A rotina de coleta checava o inventário global do herói em vez do estado `Active` individual de cada slot, fazendo o slot seguinte dropar o que o anterior havia acabado de pegar.
2. Atacar desarmado chamava `ProcessWeaponAttack` com o registrador `Y` contendo lixo residual, corrompendo endereços aleatórios da RAM.
3. Na rotina de limpeza de boot, o processador 65816 não suporta o modo de endereçamento `stz endereço, y`, gerando `Illegal addressing mode` no `ca65`.

```65816
; Limpeza válida na WRAM (65816 não possui stz addr,y)
lda #$00
ldy #.loword(WeaponC)
sta a:WeaponStruct::Active, y
sta a:WeaponStruct::Speed_X, y

; Renderização e física universais indexadas por estrutura
lda a:WeaponStruct::X_Pos, y
sta OAMMIRROR, x
```

Parametrizamos todas as rotinas de arma (`CheckWeaponPickup`, `ProcessWeaponAttack`, `UpdateProjectiles`, `ApplyWeaponCollisions` e `DrawDroppedWeapon`) para receberem o endereço de 16 bits do slot no registrador `Y`, utilizando a notação absoluta amortecida `a:WeaponStruct::Campo, y`. Adicionamos travas para abortar ataques quando `Current_Weapon_ID == WEAPON_ID_UNARMED` e higienizamos a WRAM no boot usando `lda #$00` com `sta ..., y`.