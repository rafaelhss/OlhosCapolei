---
layout: post
title: "Estado WEAPON_STATE_INACTIVE e Renderização Single-Tile vs Multi-Tile"
date: 2026-11-26
categories: snes 65816
---

Ao inicializar os slots de armas (`WeaponA` a `WeaponE`) zerando toda a memória WRAM correspondente com `0`, surgiram sprites corrompidos ("sujeiras" e tiles `0000`) grudados no personagem principal. Em seguida, ao tentar preencher `Tile_ID` e `Tile_Size` a partir da `Weapon_Data_Table`, as armas não apareciam corretamente no chão porque aquela tabela de 6 bytes guarda atributos de combate da arma equipada (dano e projétil), e não o layout visual da arma caída.

No projeto, `WEAPON_STATE_EQUIPPED` vale `0`, enquanto `WEAPON_STATE_INACTIVE` vale `3`. Ao preencher a WRAM com `0`, o motor interpretava todos os slots vazios como armas equipadas na mão do herói. Além disso, `DrawDroppedWeapon` em `Weapon2.s` opera em dois modos distintos: se `Tile_Size == 1` (*Fast Path*), desenha um único sprite 16x16 usando `Tile_ID`; se `Tile_Size != 1` (como `4`), ignora `Tile_ID` e carrega automaticamente os layouts multi-tile da `Weapon_Ground_Table` usando apenas `Weapon_ID`.

```65816
        ; Marca os 5 slots como INACTIVE (3), e não 0 (EQUIPPED)
        sep #$20
        .a8
        lda #WEAPON_STATE_INACTIVE
        sta WeaponA + WeaponStruct::Active
        sta WeaponB + WeaponStruct::Active
        sta WeaponC + WeaponStruct::Active
        sta WeaponD + WeaponStruct::Active
        sta WeaponE + WeaponStruct::Active
```

No `InitAllWeapons`, após limpar os bytes da WRAM dos 5 slots, gravamos explicitamente `#WEAPON_STATE_INACTIVE` (`3`) no campo `Active` de cada slot. Na tabela de eventos de 8 bytes do `Stage.s`, passamos `Tile_ID` (Byte 6) e `Tile_Size` (Byte 7) diretamente no evento (`$6D, $01` para armas single-tile como a pedra; `$00, $04` para multi-tile como madeira, pistola e corrente), deixando `SetupWeaponStats` apenas zerar velocidades/timers e ativar `WEAPON_STATE_GROUND`.

Separar o estado `0` (equipado) do estado `3` (inativo) eliminou os artefatos no jogador e preservou a flexibilidade para criar armas de qualquer dimensão no futuro sem engessar o código.