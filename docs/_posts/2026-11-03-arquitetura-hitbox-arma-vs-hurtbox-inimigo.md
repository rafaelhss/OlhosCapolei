---
layout: post
title: "Implementando Hitbox dedicada na WeaponStruct para combate Beat 'em Up"
date: 2026-11-03
categories: snes 65816
---

Para que o ataque físico com armas brancas (como o pedaço de madeira e o martelo) causasse dano ao `VaderCrab`, precisávamos de uma detecção de colisão precisa que não sofresse atraso quando o herói se movimenta enquanto golpeia.

Em vez de calcular projeções fixas na rotina de colisão ou depender da posição atrasada do sprite da arma após o arraste, adotamos o modelo orientado a dados onde a própria `WeaponStruct` armazena sua caixa de ataque (`Hitbox_Active`, `Hitbox_X1/X2`, `Hitbox_Y1/Y2`), calculada a partir da posição atualizada do `BigHero` durante a janela ativa do golpe (`Melee_Frame == 1`).

```65816
; Em UpdateProjectiles (Frame 1 ativo):
lda #1
sta a:WeaponStruct::Hitbox_Active, y
lda BigHero + BigHeroStruct::X_Pos
clc
adc #24
sta a:WeaponStruct::Hitbox_X1, y
```

A rotina `UpdateProjectiles` passou a ligar e atualizar as coordenadas da hitbox da arma apenas no Frame 1 da animação, enquanto `ApplyMeleeWeaponCollisions` na `Main.s` executa a intersecção AABB em 16 bits contra a `Hurtbox` do inimigo.