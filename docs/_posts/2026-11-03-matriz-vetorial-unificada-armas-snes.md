---
layout: post
title: "Matriz Bidimensional de Vetores para Animação de Armas Multi-Tile"
date: 2026-11-03
categories: snes 65816
---

Com a expansão do arsenal do jogo para além do pedaço de madeira (`Wood`), manter tabelas estáticas separadas e blocos repetitivos de comparação (`cmp`/`beq`) para cada arma multi-tile em `Weapon.s` tornaria o código rígido e difícil de escalar.

Para evitar que offsets ímpares gerassem quebra de limite de banco (Bank Boundary Crossing) e projetassem lixo gráfico na tela, a resolução dinâmica de ponteiros na ROM precisava operar com matemática vetorial em 16-bit puro (`.a16`) combinando o identificador da arma com a variação do combo e o frame atual do golpe.

```65816
; Calcula deslocamento interno: ((Anim_Variation * 3) + Melee_Frame) * 2
asl
clc
adc a:WRMP_Tmp
clc
adc [DP_WEAPON_DATA_PTR], #WeaponStruct::Melee_Frame
and #$00FF
asl
tay
```

Substituímos a `Weapon_Wood_Anims_Table` pela `Weapon_Anims_Table`, uma matriz mestra indexada pelo novo atributo `Weapon_ID` da `WeaponStruct` que aponta para sub-tabelas lineares 3x3 de cada arma. A rotina `Fetch_Weapon_Frame_Vector` calcula o endereço exato do layout na ROM e entrega o ponteiro pronto para `DrawDroppedWeapon` renderizar os tiles e `UpdateProjectiles` ativar a hitbox.

Regra de ouro: Utilize tabelas mestras de ponteiros indexadas por ID para desacoplar a lógica de renderização e colisão dos dados específicos de cada equipamento, mantendo sempre máscaras `and #\$00FF` antes de deslocamentos em 16-bit.