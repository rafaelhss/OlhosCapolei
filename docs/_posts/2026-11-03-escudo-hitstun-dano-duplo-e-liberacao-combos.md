---
layout: post
title: "Eliminando dano duplo no herói e liberando combos sequenciais no inimigo"
date: 2026-11-03
categories: snes 65816
---

Durante o combate, o herói sofria dois ou três hits seguidos de um único golpe do `VaderCrab`, enquanto o caranguejo ficava totalmente invencível durante sua animação de dor (`HurtTimer`), impedindo a execução de combos consecutivos.

O dano múltiplo no herói ocorria porque a hitbox da garra do caranguejo (32 pixels) era maior que o recuo do knockback (16 pixels), e `ApplyDamageToHero` não bloqueava a entrada explicitamente pelo `HurtTimer` do protagonista. Já no inimigo, o filtro `lda VaderCrab + VaderCrabStruct::HurtTimer / bne Exit` descartava novos golpes durante o hitstun.

```65816
; Escudo atômico na primeira linha de ApplyDamageToHero:
lda BigHero + BigHeroStruct::HurtTimer
bne @AbortDamage            ; Impede dano enquanto o herói está em hitstun

; Em MoveVaderCrab (quando atingido durante combo):
stz VaderCrab + VaderCrabStruct::Hitbox_Active ; Cancela o ataque do inimigo
```

Adicionamos a verificação imediata de `HurtTimer` no início de `ApplyDamageToHero` para proteger o herói, e removemos essa trava em `ApplyMeleeWeaponCollisions` para que o caranguejo permaneça vulnerável a combos enquanto seu ataque ativo é cancelado.