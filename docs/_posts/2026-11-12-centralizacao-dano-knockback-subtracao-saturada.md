---
layout: post
title: "Centralizando Dano e Knockback com Subtração Saturada no 65816"
date: 2026-11-12
categories: snes 65816
---

No arquivo `Main.s`, a lógica de reação ao impacto dos inimigos estava duplicada em quatro rotinas de colisão distintas (`ApplyBulletCollisions`, `ApplyBullet2Collisions`, `ApplyWeaponCollisions` e `ApplyMeleeWeaponCollisions`). Além de repetir o cálculo de direção de knockback, clamp nas bordas da tela e disparo da partícula `Pow`, subtrair dano diretamente sem checagem em 8 bits causaria *underflow* (um inimigo com 1 de HP tomando 2 de dano passaria a ter 255 de HP).

Para resolver isso de forma limpa e legível sem depender de `php`/`plp` na pilha para preservar flags, definimos uma convenção de passagem de parâmetros via variáveis na Direct Page (`z:DP_TEMP_00` a `z:DP_TEMP_03`) alimentando uma única sub-rotina compartilhada (`ApplyEnemyHit`). Na redução do HP, aplicamos subtração saturada testando a flag *Carry* (`bcs`) logo após o `sbc`.

```65816
; Subtração saturada (Clamp em 0) na rotina centralizada ApplyEnemyHit
lda a:MeleeCrabStruct::HP, y
sec
sbc z:DP_TEMP_01                ; Desconta o dano passado via Direct Page
bcs @SalvaHP                    ; Se Carry = 1, não houve underflow (HP >= 0)
lda #0                          ; Satura em 0 se passou de zero
@SalvaHP:
sta a:MeleeCrabStruct::HP, y
```

Cada rotina de colisão agora apenas valida a interseção AABB, grava duração do `HurtTimer`, dano, força do knockback e direção (usando o próprio bit de sinal do `Speed_X` nos projéteis ou `Facing` no golpe corpo a corpo) na Direct Page, e chama `jsr ApplyEnemyHit`. Isso eliminou código redundante e garantiu que todas as armas respeitem os limites horizontais da tela.