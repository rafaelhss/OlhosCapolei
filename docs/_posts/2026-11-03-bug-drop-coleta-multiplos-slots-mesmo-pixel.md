---
layout: post
title: "Corrigindo teletransporte de armas no drop e loop de coleta no mesmo pixel"
date: 2026-11-03
categories: snes 65816
---

Durante os testes de inventário em `BigHero.s`, ocorreram dois bugs encadeados: primeiro, ao apertar o botão para soltar a arma equipada, todas as outras armas caídas no cenário eram teletransportadas para o pé do herói; segundo, quando duas armas ficavam sobrepostas no mesmo pixel, a arma parecia grudar na mão do personagem sem conseguir ser largada.

A causa raiz estava no laço sequencial de `CheckPickupButton` na `Main.s`/`BigHero.s`, que testa `WeaponA`, `WeaponB` e `WeaponC` em sequência no mesmo frame. Sem validação de estado, `@DropWeapon` reposicionava slots que já estavam no chão (`WEAPON_STATE_GROUND`). E, mesmo após filtrar o drop, ao largar `WeaponA` sobre `WeaponB`, a rotina continuava no mesmo frame e coletava `WeaponB` instantaneamente.

```65816
; Em CheckPickupButton: salva o ID antes de testar os slots
lda BigHero + BigHeroStruct::Current_Weapon_ID
sta z:DP_TEMP_01

ldy #.loword(WeaponA)
jsr CheckWeaponPickup
lda BigHero + BigHeroStruct::Current_Weapon_ID
cmp z:DP_TEMP_01
bne CheckAttackButton ; Aborta o frame se houve coleta ou drop
```

Inserimos uma trava `cmp #WEAPON_STATE_EQUIPPED / bne @Exit` no topo de `@DropWeapon` e adicionamos um sensor de mudança de `Current_Weapon_ID` entre as chamadas de cada slot para interromper a varredura no instante em que uma ação ocorre.