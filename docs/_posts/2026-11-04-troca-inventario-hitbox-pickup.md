---
layout: post
title: "Correcao da Troca de Armas no Inventario e Alinhamento da Caixa de Pickup"
date: 2026-11-04
categories: snes 65816
---

Identificamos três falhas de lógica na manipulação de itens em `Weapon.s` e `BigHero.s`: a `WeaponE` não era arrastada por um erro de digitação no `.import` e ponteiro errado em `LoadActiveWeaponToY`; ao pegar uma arma segurando outra, a antiga caía no chão mantendo o layout visual de equipada (`Picked`); e a detecção de coleta exigia que o herói passasse a cabeça sobre o item.

Na troca de itens, o inventário atualizava o novo `Weapon_ID` sem resetar o estado `Active` do slot anterior para `WEAPON_STATE_GROUND` nem atualizar suas coordenadas de queda. Já na detecção de coleta, o cálculo comparava `BigHeroStruct::Y_Pos` (topo do sprite de 64 pixels) diretamente com o chão, posicionando a área de pickup da cintura para cima.

```65816
; Desloca a ancora Y do heroi em +48 pixels para alinhar a coleta aos pes
lda BigHero + BigHeroStruct::Y_Pos
clc
adc #48
sec
sbc a:WeaponStruct::Y_Pos, y
```

Corrigimos o `.import WeaponE` e o retorno `.loword(WeaponE)` em `LoadActiveWeaponToY`. Em `CheckWeaponPickup`, adicionamos a rotina de desequipamento forçado do slot antigo antes de coletar o novo e somamos `+48` pixels ao `Y_Pos` do herói no teste de distância AABB para alinhar a coleta aos pés.