---
layout: post
title: "Corrigindo Hit Duplo em Golpes Melee e Armas Arremessadas"
date: 2026-11-12
categories: snes 65816
---

Durante os testes de combate, os inimigos estavam sofrendo dano duplo ao serem atingidos tanto por golpes corpo a corpo (madeira/corrente) quanto por armas arremessadas, enquanto os tiros (`Bullet`) aplicavam o dano corretamente apenas uma vez.

A investigação no `Weapon.s` e no `Main.s` revelou duas causas distintas: no golpe corpo a corpo, a rotina `UpdateProjectiles` reativava `Hitbox_Active = 1` durante os 5 frames ativos do ataque (`Melee_Timer` entre 10 e 6), mas o `HurtTimer` aplicado ao inimigo era de apenas 10 frames, permitindo um segundo acerto no mesmo balanço (somado ao dano configurado em 2). Já nas armas arremessadas, após o impacto e o quique (`Speed_Y = $FC`), a arma permanecia com o estado `WEAPON_STATE_THROWN` no ar, acertando o mesmo inimigo novamente caso o `HurtTimer` de 30 frames expirasse antes de ela tocar o chão.

```65816
; Ao acertar um inimigo, a arma arremessada muda para estado de ricochete inofensivo
lda #WEAPON_STATE_BOUNCING
sta a:WeaponStruct::Active, y

; No UpdateProjectiles (Weapon.s), continua aplicando gravidade até o chão
cmp #WEAPON_STATE_BOUNCING
beq @StartFisica
```

Ajustamos o dano base para `1`, aumentamos o `HurtTimer` do golpe melee para `15` frames (cobrindo toda a janela da animação de ataque) e criamos o estado `WEAPON_STATE_BOUNCING` para armas arremessadas. Assim, a arma continua obedecendo à gravidade após quicar no inimigo, mas não entra mais na rotina de colisão ofensiva até cair no chão.