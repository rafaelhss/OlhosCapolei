---
layout: post
title: "Roteamento de Comportamento por Weapon ID: Melee Combo vs Arremesso"
date: 2026-11-01
categories: snes 65816
---

Armas de arremesso (como a pedra e o martelo) e a arma corpo a corpo (o pedaço de pau de 4 blocos, `WEAPON_ID_WOOD`) estavam apresentando comportamento idêntico, disparando porretadas invisíveis em vez de voar em parábola.

Isso acontecia porque tanto o gatilho de ataque em `BigHero.s` quanto o motor temporal `UpdateMeleeCombo` em `Weapon.s` inicializavam e decrementavam o `Melee_Timer` para qualquer arma equipada, sem filtrar a categoria do item.

```65816
; Filtro de categoria no início de UpdateMeleeCombo (Weapon.s)
lda a:WeaponStruct::Weapon_ID, y
cmp #WEAPON_ID_WOOD
beq IdIsMelee
jmp MeleeCombo_Abort
```

Implementamos um roteador explícito baseado no `Weapon_ID` em ambos os arquivos: se o item equipado for `WEAPON_ID_WOOD`, o sistema engaja o motor *Dial-A-Combo*; para qualquer outro ID, o gatilho dispara `ProcessWeaponAttack` (física de projétil) e limpa a mão do herói, enquanto `UpdateMeleeCombo` aborta a execução.