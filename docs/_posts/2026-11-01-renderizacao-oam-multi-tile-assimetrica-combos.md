---
layout: post
title: "Roteamento Dinâmico de Matrizes OAM Multi-Tile (4 Blocos) para Combos"
date: 2026-11-01
categories: snes 65816
---

A arma corpo a corpo (`WEAPON_ID_WOOD`) é composta por 4 sprites de 16x16 pixels, mas o motor gráfico original assumia layouts fixos para armas multi-tile, não refletindo os diferentes golpes e frames da sequência de combos.

Para suportar animações assimétricas sem alterar o loop principal de escrita na OAM, cada golpe do combo (*Jab 1*, *Jab 2*, *Cruzado* e *Finalizador*) precisava apontar dinamicamente para sua própria tabela de 16 bytes na ROM de acordo com o estágio atual (`Combo_Step`) e o momento do golpe (`Melee_Frame`).

```65816
; Exemplo de matriz OAM de 16 bytes (4 blocos x 4 bytes)
Wood_Layout_Jab1_Impact:
    .byte 16, <( 0), $4C, $35, 32, <( 0), $4E, $35
    .byte 16, <(16), $5C, $35, 32, <(16), $5E, $35
```

Criamos tabelas de layout de 16 bytes para os estados de preparação, impacto e recuperação de cada golpe e adicionamos uma árvore de decisão em `@ProcessMultiTile` (`Weapon.s`) que carrega o endereço correspondente no ponteiro `z:DP_HERO_LAYOUT_PTR` antes de executar o loop de renderização OAM.