---
layout: post
title: "Extração de Helpers de Vulnerabilidade, Morte do Herói e Limpeza de BG3"
date: 2026-12-10
categories: snes 65816
---

Em `Collision.s`, as mesmas verificações de invencibilidade (inimigo morto/morrendo, em hitstun ou Stomper no ar) estavam copiadas em três rotinas de colisão, assim como a inicialização do estado de morte do `BigHero` e a limpeza dos 1024 entries do tilemap de BG3 (`$5000`–`$53FF`) entre `Init.s` e `HUD.s`.

Manter sequências idênticas de escrita em registradores de PPU (`VMAINC`, `VMADDL`, `VMDATAL`, `VMDATAH`) ou transições de estado do jogador espalhadas por múltiplos arquivos aumenta o risco de dessincronização quando uma nova variável de estado (como `Consecutive_Hits` ou `SuperKnock_Timer`) é adicionada à struct.

```65816
.proc ClearBG3Tilemap
        lda #$80
        sta VMAINC
        ldx #$5000
        stx VMADDL
        ldx #0
@Loop:
        stz VMDATAL
        stz VMDATAH
        inx
        cpx #1024               ; 32x32 tiles = 1024 entries
        bcc @Loop
        rts
.endproc
```

Extraímos `IsEnemyVulnerable`, `IsHeroVulnerable` e `StartHeroDeath` em `Collision.s`, além de exportar `ClearBG3Tilemap` em `HUD.s` para ser reutilizada por `Init.s` e `InitMenuScreen`. Também unificamos `SetupPreSpawnMeleeStats` em `Init.s` para reutilizar `SetupDefaultMeleeStats`.

Isolar regras de estado e rotinas de limpeza de VRAM em helpers dedicados simplifica a manutenção e evita estados inconsistentes entre telas e sistemas de combate.

