---
layout: post
title: "Alinhamento do Segmento BSS e Arquitetura Polimórfica de Entidades no ca65"
date: 2026-10-29
categories: snes 65816
---

O linker `ld65` emitia o aviso `Warning: Segment 'BSS' isn't aligned properly`, e a reserva manual de bytes (`.res 32`) para o pool de projéteis misturada com structs adjacentes causava sobreposição de memória na WRAM entre projéteis, armas no chão e inimigos. Paralelamente, havia a necessidade de permitir que tanto o herói quanto os inimigos compartilhassem as mesmas rotinas de coleta e arremesso de itens.

No `ca65`, declarar tamanhos fixos manualmente em vez de usar o tamanho real da estrutura (`.sizeof`) gera desalinhamento quando os loops caminham pela memória. Além disso, sem a diretiva `align = $100` no `MemoryMap.cfg`, o segmento `BSS` na `GAMERAM` pode iniciar em fronteiras desalinhadas para operações de 16 bits no barramento real do SNES.

```65816
; Cabeçalho simétrico compartilhado no início de todas as entidades
.struct BaseEntityStruct
    X_Pos               .byte
    Y_Pos               .byte
    Tile_Count          .byte
    Anim_Timer          .byte
    Anim_Frame          .byte
    Facing              .byte
    Current_Weapon_ID   .byte
.endstruct

; Alocação exata no BSS usando multiplicador da struct
Projectile_Pool:      .tag ProjectileEntity, 4
Ground_Weapon_Table:  .tag DroppedWeaponEntity, 4
```

Corrigimos o `MemoryMap.cfg` adicionando `align = \$100` ao segmento `BSS`, substituímos as reservas manuais por `.tag Struct, 4` com saltos calculados via `.sizeof()`, e criamos uma `BaseEntityStruct` espelhada no início de `BigHeroStruct`, `VaderCrabStruct` e `PennyCrabStruct`. Assim, as rotinas de arma recebem o endereço da entidade no registrador `X` e operam de forma agnóstica.

Regra de ouro: nunca use números mágicos para reservar ou percorrer arrays de structs no `ca65`; amarre tudo com `.tag`, `.sizeof()` e mantenha cabeçalhos simétricos para compartilhar lógica entre jogador e IA.