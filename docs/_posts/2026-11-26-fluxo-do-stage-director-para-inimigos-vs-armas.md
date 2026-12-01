---
layout: post
title: "Controle de Fluxo do Stage Director: Bloqueio de Inimigos vs Descarte de Armas"
date: 2026-11-26
categories: snes 65816
---

Após integrar o spawn de armas no `UpdateStageDirector` do `Stage.s`, as armas passaram a aparecer no início da fase, mas apenas o primeiro inimigo surgia e todos os inimigos seguintes sumiam. O roteiro da fase havia sido preenchido com 6 armas disparadas em `Trigger_Cam_X = 0`, excedendo os 5 slots disponíveis na WRAM (`WeaponA` a `WeaponE`).

O `UpdateStageDirector` lê a tabela de eventos sequencialmente e só avança o ponteiro `Stage_Script_Ptr` quando executa `@AdvanceScript`. Quando o código tentava spawnar a 6ª arma e encontrava todos os 5 slots ocupados, ele executava um `rts` prematuro sem avançar o ponteiro. Com isso, o diretor ficava congelado naquele evento frame após frame e nunca alcançava as entradas posteriores dos inimigos.

```65816
        ldx #.loword(WeaponE)
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_INACTIVE
        beq @WeaponSlotFound

        ; Todos os 5 slots ocupados: pula a arma excedente para não travar o roteiro
        bra @AdvanceScript
```

Ajustamos o final da rotina `@SpawnWeapon` no `Stage.s` para saltar para `@AdvanceScript` (`bra @AdvanceScript`) sempre que os 5 slots de armas estiverem cheios, mantendo o comportamento de espera (`rts` sem avançar) exclusivamente para o caminho de inimigos.

Em um Beat 'em Up, inimigos sem slot livre devem pausar o script para não perder hordas obrigatórias, enquanto armas excedentes devem avançar o ponteiro para nunca travar a progressão da fase.