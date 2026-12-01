---
layout: post
title: "Refatoração de Menu no BG3 e Proteção de VRAM/WRAM no Hardware Real"
date: 2026-11-30
categories: snes 65816
---

Substituir os sprites de texto do menu (`STAGE 1` / `STAGE 2`) por `FASE 1` e `FASE 2` no BG3 revelou dois problemas críticos: ao iniciar a fase pelo menu surgiam tiles do cenário fora de lugar no céu, e no console SNES real o menu inicializava com `BOY`, barras de vida e `GAME OVER` sujando a tela no boot.

O primeiro problema ocorria porque `UpdateMenu` chamava `InitDemo` com a interrupção `NMI` ainda ativa (`NMITIMEN`), fazendo `UpdateBG3HUD` alterar o registrador `VMADDL` no meio da cópia dos tilemaps em `BuildTestBackgrounds`. O segundo problema acontecia porque, no hardware real, a WRAM não liga zerada no cold boot, deixando `HUD_Dirty_Flag` e `GameOver_Shown` com lixo diferente de zero no primeiro VBlank.

```65816
        lda #$80                        ; Forced Blank antes de mexer na VRAM
        sta INIDISP
        stz NMITIMEN                    ; Desliga NMI para não interromper InitDemo
        lda #GAME_STATE_PLAYING
        sta Game_State
        jsr InitDemo
```

Desligamos `NMITIMEN` antes de chamar `InitDemo` ao sair do menu, zeramos explicitamente `GameOver_Shown`, `SlowMo_Counter` e `HUD_Dirty_Flag` no início de `InitDemo` e restringimos `UpdateBG3HUD` para executar somente quando `Game_State == GAME_STATE_PLAYING`.

Regra de ouro: no SNES físico, nunca confie que variáveis na WRAM começam em zero no power-on, e sempre desabilite o NMI antes de rotinas longas de escrita na VRAM fora do VBlank.