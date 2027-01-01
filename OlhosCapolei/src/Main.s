; -----------------------------------------------------------------------------
;   File: Main.s (Edicão Elegante & Otimizada - Pipeline de Auto-polling)
;   Description: Displays a sprite movable with the dpad
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     ResetHandler        
.export     NMIHandler
.export HideUnusedOAMSlots
.export Stage_Timer_Frames, Stage_Timer_Sec, Stage_Timer_Min
.export Stage_Attacks_Total, Stage_Attacks_Landed, Stage_Damage_Taken

;-------------------------------------------------------------------------------

;----- Assembler Directives ----------------------------------------------------
.p816                           ; Habilita o conjunto de instrucões do 65816
;-------------------------------------------------------------------------------

;----- Includes ----------------------------------------------------------------
.include "Assets.inc"
.include "GameConstants.inc"
.include "Init.inc"
.include "InitSNES.inc"
.include "Input.inc"
.include "Joypad.inc"
.include "MemoryMapWRAM.inc"
.include "PPU.inc"
.include "Registers.inc"
.INCLUDE "BigHero.inc"
.include "MeleeCrab.inc"
.INCLUDE "Weapon2.inc"
.INCLUDE "Bullet.inc"
.INCLUDE "Util.inc"
.INCLUDE "Stage.inc"
.INCLUDE "Collision.inc"
.INCLUDE "HUD.inc"
.INCLUDE "Effects.inc"
.INCLUDE "EnemyAI.inc"
.INCLUDE "Audio.inc"
.INCLUDE "StomperCrab.inc"
.INCLUDE "SpecialItems.inc"
.INCLUDE "MiniCrabSwarm.inc"
.include "MediumCrab.inc"
.INCLUDE "BossArena.inc"
.INCLUDE "ChemicalBoss.inc"
.INCLUDE "Altern8Boss.inc"   
.INCLUDE "SkyArena.inc"
           

.import UpdateAltern8Boss               ; <-- lógica/IA do Boss 2
.import DrawAltern8Boss                 ; <--desenho na OAMMIRROR do Boss 2


.import UpdateAllEnemyBullets
.import DrawAllEnemyBullets
.import UpdateGoSignAnim
.import UpdateRaveColorMath
.import UpdateTechnoText
.import UpdateRaveBritneyVRAM
.import DrawRaveBritney
.import UpdateSuperSequence
.import UpdateAllWeapons
.import DrawAllGroundWeapons
.import InitAllMeleeCrabs, InitAllWeapons, ResetEnemyBullets, ResetSpecialItems, Stage1_Boss_Script
.import UpdateBossVictory
.import DrawBossVictorySummary
.import ClearBG3Tilemap
.import ApplyBossVictoryDimEffect
.import UpdateStageFadeIn, Sky_BG1_Scroll_Y, Sky_BG2_Scroll_Y


;-------------------------------------------------------------------------------


.segment "CODE"
;-------------------------------------------------------------------------------
;   PONTO DE ENTRADA DO SISTEMA (Boot seguro em Hardware Real)
;-------------------------------------------------------------------------------
.proc   ResetHandler
        sei                     ; Desabilita interrupcões de hardware
        cld                     ; Desativa modo decimal binário (Crítico para Everdrive)
        clc
        xce                     ; Transiciona o 65816 para Modo Nativo

        jmp   _ResetAlign       ; Sincroniza o Program Bank Register (K) para $00
        
_ResetAlign:
        rep #$10                ; Índices X/Y travados em 16-bit (.i16)
        sep #$20                ; Acumulador A travado em 8-bit (.a8)
        
        lda #$8f                ; Forca V-Blank imediato (Desliga a tela)
        sta INIDISP
        stz NMITIMEN            ; Garante NMI desligado durante limpezas
        
        ldx #$1fff              ; Aponta a Pilha para o topo da página espelho
        TXS
        

        ; Zera toda a WRAM baixa ($0000-$1EFF) para eliminar lixo de Flashcart!
        ldx #$0000
@ClearLowWRAM:
        stz $0000, x
        inx
        cpx #$1f00
        bne @ClearLowWRAM

        jsr ClearProjectilePool 
        jsr ClearRegisters
        jsr ClearVRAM
        jsr ClearCGRAM
        jsr ClearOAMRAM
        jsr InitDemo            ; Executa inicializacão customizada e ativa PPU

        
        ; --- ENTRADA EM AMBIENTE DE EXECUcÃO REAL ---
        lda #$81                ; ◄ AUTO-POLLING LIGADO: Habilita NMI ($80) + Auto-read ($01)
        sta NMITIMEN
        cli                     ; Corta a trava global de interrupcões da CPU


        stz Game_State                  ; Começa no Menu (GAME_STATE_MENU)
        stz Current_Stage               ; Fase 1 selecionada por padrão
        jsr InitMenuScreen              ; Prepara a tela do menu


        jmp GameLoop            
.endproc
;-------------------------------------------------------------------------------




; -------------------------------------------------------------------------------
;   ENGINE GAME LOOP (Pipeline Limpo de Alta Performance)
; -------------------------------------------------------------------------------
.proc   GameLoop
        wai                     
        inc FrameCounter

        ; 1. INPUT & ÁUDIO
        jsr ReadJoypad1 
        jsr UpdateAudio

        lda Game_State
        cmp #GAME_STATE_MENU
        bne @CheckTransition
        jsr UpdateMenu
        JMP GameLoop
@CheckTransition:
        cmp #GAME_STATE_BOSS_TRANSITION
        bne @CheckVictory
        jsr UpdateBossTransition
        JMP GameLoop

@CheckVictory:
        CMP #GAME_STATE_BOSS_VICTORY
        BNE @RunGameplay

        lda Current_Stage
        cmp #STAGE_3
        beq @RunStage3Victory

        JSR MoveBigHero
        jsr UpdateBossVictory
        JMP GameLoop

@RunStage3Victory:
        jsl SkyArena_Update
        jsr UpdateStage3Victory
        JMP GameLoop


@RunGameplay:
        lda Current_Stage
        cmp #STAGE_3
        bne @Run25DGameplay

        ; Se o heroi ja morreu na Fase 3, executa o fluxo normal de Game Over!
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        beq @DoGameOver

        jsr UpdateStageTimer
        jsl SkyArena_Update
        jmp GameLoop



@Run25DGameplay:
        jsr UpdateFloorHDMA




        ; 2. VERIFICAÇÃO DE ESTADOS DO HERÓI (MORTE / CÂMERA LENTA)
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        beq @DoGameOver
        cmp #STATE_DYING
        beq @DoSlowMo

@NormalGameSpeed:

        jsr UpdateStageTimer

        ; 3. DIRETOR, FÍSICA E ENTIDADES
        jsr UpdateStageDirector
        jsr MoveBigHero
        jsr UpdateHeroCenterCoords
        jsr UpdateHitMosaic
        jsr UpdateSuperSequence
        jsr UpdateAllEnemies
        jsr UpdateAllWeapons
        jsr UpdateAllBullets
        jsr UpdateAllEnemyBullets
        JSR UpdateAllSpecialItems
        
        ; Atualiza apenas o Chefe da fase atual
        lda Current_Stage
        cmp #STAGE_2
        beq @UpdateBoss2
        jsr UpdateChemicalBosses
        bra @AfterUpdateBoss
@UpdateBoss2:
        jsl UpdateAltern8Boss
@AfterUpdateBoss:
        
        jsr UpdateAllCollisions

        jsr UpdateMiniCrabSwarm
        jsr UpdateAllMediumCrabs        



        ; 4. RENDERIZAÇÃO FINAL (OAMMIRROR)
        jsr RenderGameplayFrame
        jmp GameLoop

@DoGameOver:
        jsr UpdateGameOverState
        jmp GameLoop

@DoSlowMo:
        inc SlowMo_Counter
        lda SlowMo_Counter
        and #%00000011
        beq @NormalGameSpeed
        jmp GameLoop
.endproc

.proc RenderGameplayFrame
        JSR ClearOAMHighTable

        LDX #$0000   


        ; Desenha apenas o Chefe da fase atual (preserva X como offset da OAMMIRROR)
        lda Current_Stage
        cmp #STAGE_2
        beq @DrawBoss2
        jsr DrawChemicalBosses
        bra @AfterDrawBoss
@DrawBoss2:
        jsl DrawAltern8Boss
@AfterDrawBoss:
  
        jsr DrawAllBullets
        jsr DrawAllEnemyBullets
        jsr DrawAllActorsSorted
        jsr DrawRaveBritney
        JSR DrawMiniCrabSwarm
        jsr DrawAllSpecialItems



        JSR DrawAllGroundWeapons

        jsr DrawHUDPortraits
        JSR DrawHUDCollectibles
        
        JSR HideUnusedOAMSlots
.endproc


.proc UpdateStageTimer
        .a8
        .i16
        inc Stage_Timer_Frames
        lda Stage_Timer_Frames
        cmp #60
        bcc @Done
        stz Stage_Timer_Frames
        inc Stage_Timer_Sec
        lda Stage_Timer_Sec
        cmp #60
        bcc @Done
        stz Stage_Timer_Sec
        lda Stage_Timer_Min
        cmp #99
        bcs @Done
        inc Stage_Timer_Min
@Done:
        rts
.endproc


.proc UpdateGameOverState
        lda GameOver_Shown
        bne @WaitStart
        lda #1
        sta GameOver_Shown
        sta HUD_Dirty_Flag

@WaitStart:
        jsr UpdateGameOverMosaic

        ; Na Fase 3, mantem os MiniCrabs remanescentes caindo ate sairem da tela
        lda Current_Stage
        cmp #STAGE_3
        bne @CheckStartButton

        jsr ClearOAMHighTable
        ldx #$0000
        jsl SkyArena_UpdateGameOver
        jsr HideUnusedOAMSlots

@CheckStartButton:
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @Done

        ; Limpa mosaico e scrolls residuais antes de voltar ao menu
        stz Mosaic_Level
        stz Mosaic_Timer
        stz MOSAIC
        stz BG1VOFS
        stz BG1VOFS
        stz BG2VOFS
        stz BG2VOFS

        lda Current_Stage
        cmp #STAGE_3
        bne @ReturnToMenu

        ; Restaura os sprites originais na VRAM (cabeca do BigHero usada de cursor no menu)
        lda #$80
        sta INIDISP
        ;jsr LoadAssets
        lda #$0F
        sta INIDISP

@ReturnToMenu:
        stz Current_Stage
        stz Game_State
        jsr InitMenuScreen
@Done:
        rts
.endproc

; -----------------------------------------------------------------------------
; UpdateStage3Victory (near - aguarda START no sumario da Fase 3 e volta ao menu)
; -----------------------------------------------------------------------------
.proc UpdateStage3Victory
        sep #$20
        rep #$10
        .a8
        .i16

        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @Done

        stz Go_Sign_Timer
        stz Go_Sign_Dirty
        stz Victory_Summary_Drawn
        lda #$E0
        sta COLDATA
        stz BG1VOFS
        stz BG1VOFS
        stz BG2VOFS
        stz BG2VOFS

        stz Current_Stage
        stz Game_State
        jsr InitMenuScreen
@Done:
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateHeroCenterCoords
;-------------------------------------------------------------------------------
.proc UpdateHeroCenterCoords
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #16
        sta z:DP_HERO_CENTER_X
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #32
        sta z:DP_HERO_CENTER_Y
        rts
.endproc

;-------------------------------------------------------------------------------
;   HideUnusedOAMSlots (Esconde sprites restantes fora da tela)
;-------------------------------------------------------------------------------
.proc HideUnusedOAMSlots
@Loop:
        cpx #512
        bcs @Done
        inx
        lda #$E0
        sta OAMMIRROR, x
        inx
        inx
        inx
        bra @Loop
@Done:
        rts
.endproc


.proc ClearOAMHighTable
        ldx #0
@Loop:
        stz OAMMIRROR + $0200, x
        inx
        cpx #32
        bcc @Loop
        rts
.endproc



;-------------------------------------------------------------------------------
;   EXECUcÃO AUTOMÁTICA EM V-BLANK (Hardware real manipula OAM aqui)
;-------------------------------------------------------------------------------
.proc   NMIHandler
        php                     ; Salva P (status original do GameLoop)
        rep #$30                ; Força A, X e Y para 16-bit para salvar os 16 bits completos!
        .a16
        .i16
        pha                     ; Salva A (16-bit completo)
        phx                     ; Salva X (16-bit completo)
        phy                     ; Salva Y (16-bit completo)

        sep #$20                ; Agora sim pode usar A em 8-bit e X/Y em 16-bit com segurança!
        .a8
        .i16

        lda RDNMI               ; Lê e limpa o flag indicador de interrupção de NMI

        jsr UpdateStageFadeIn
        
        ; 1. Envia OAMMIRROR via DMA
        tsx
        pea OAMMIRROR
        jsr UpdateOAMRAM
        txs

        ; 3. Atualiza o Scroll do BG2 (Prédios - Velocidade 0.5x / Parallax)
        rep #$20
        .a16
        lda Camera_X
        lsr
        sep #$20
        .a8
        sta BG2HOFS
        xba
        sta BG2HOFS

        ; 4. Efeito de Terremoto (Screen Shake no impacto do Stomper)
        lda Screen_Shake_Timer
        beq @NoScreenShake
        dec Screen_Shake_Timer
        and #$01
        beq @ShakeUp
        lda #3
        bra @WriteVOFS
@ShakeUp:
        lda #<(-3)
        bra @WriteVOFS
@NoScreenShake:
        lda #0
@WriteVOFS:
        sta BG1VOFS
        stz BG1VOFS
        sta BG2VOFS
        stz BG2VOFS


         ; 5. Atualizações de VRAM (HUD, placa GO GO GO e texto TECHNO)
         ; No NMIHandler do Main.s:
        LDA Game_State
        cmp #GAME_STATE_PLAYING
        beq @RunGameplayNMI
        cmp #GAME_STATE_BOSS_VICTORY
        bne @SkipGameplayNMI

        lda Victory_Summary_Drawn
        bne @CheckDrawSummary
        ; Frame 1 da vitória: apenas limpa o tilemap BG3
        lda #1
        sta Victory_Summary_Drawn
        jsr ClearBG3Tilemap
        jmp @SkipGameplayNMI

@CheckDrawSummary:
        cmp #1
        bne @SkipVictorySummary
        ; Frame 2 da vitória: desenha o sumário e escurece BG1/BG2
        lda #2
        sta Victory_Summary_Drawn
        jsr DrawBossVictorySummary
        jsr ApplyBossVictoryDimEffect


@SkipVictorySummary:
        jsr UpdateGoSignAnim
        JMP @SkipGameplayNMI


     
@RunGameplayNMI:
        jsr UpdateBG3HUD
        jsr UpdateGoSignAnim
        jsr UpdateTechnoText
        jsr UpdateRaveBritneyVRAM

        LDA Current_Stage
        cmp #STAGE_3
        bne @NormalGameplayNMI

        lda Sky_BG1_Scroll_Y
        sta BG1VOFS
        lda Sky_BG1_Scroll_Y+1
        sta BG1VOFS
        lda Sky_BG2_Scroll_Y
        sta BG2VOFS
        lda Sky_BG2_Scroll_Y+1
        sta BG2VOFS
        jmp @SkipGameplayNMI

@NormalGameplayNMI:



        ; 6. Configura HDMA e Color Math para o frame que vai começar
        jsr ApplyEffectsHDMA
        JSR UpdateRaveColorMath
        
        LDA Boss_Arena_Active
        beq @SkipClubNMI
        lda Game_State
        cmp #GAME_STATE_BOSS_VICTORY
        beq @SkipClubNMI
        jsr UpdateClubBGNMI
@SkipClubNMI:
@SkipGameplayNMI:
        ; --- RESTAURA TODOS OS REGISTRADORES DO GAMELOOP ANTES DO RTI ---
        rep #$30                ; Volta A, X e Y para 16-bit para restaurar os 16 bits completos!
        .a16
        .i16
        ply                     ; Restaura Y original do GameLoop
        plx                     ; Restaura X original do GameLoop
        pla                     ; Restaura A original do GameLoop
        plp                     ; Restaura P original (tamanhos .a/.i e flags do GameLoop)
        rti
.endproc

;-------------------------------------------------------------------------------
;   VETOR DE PROSPECcÃO DE HARDWARE
;-------------------------------------------------------------------------------
.proc   IRQHandler
        rti
.endproc






;-------------------------------------------------------------------------------
;   ALOCAÇÃO DE VARIÁVEIS NA WRAM (Organizada por Domínio)
;-------------------------------------------------------------------------------
.segment "BSS"

; --- Entidades & Projéteis ---
.export BigHero, PennyCrab, VaderCrab, DengueCrab, RapaNuiCrab
.export WeaponA, WeaponB, WeaponC, WeaponD, WeaponE
.export Bullet, Bullet2, EnemyBullet1, EnemyBullet2, SpecialItem1, SpecialItem2

BigHero:         .tag BigHeroStruct
PennyCrab:       .tag MeleeCrabStruct
VaderCrab:       .tag MeleeCrabStruct
DengueCrab:      .tag MeleeCrabStruct
RapaNuiCrab:     .tag MeleeCrabStruct

WeaponA:         .tag WeaponStruct
WeaponB:         .tag WeaponStruct
WeaponC:         .tag WeaponStruct
WeaponD:         .tag WeaponStruct
WeaponE:         .tag WeaponStruct
Reserve_Weapon_Ptr: .res 2
.export Reserve_Weapon_Ptr

Bullet:          .tag BulletStruct
Bullet2:         .tag BulletStruct
EnemyBullet1:    .tag EnemyBulletStruct
EnemyBullet2:    .tag EnemyBulletStruct
SpecialItem1:    .tag SpecialItemStruct
SpecialItem2:    .tag SpecialItemStruct

; --- Sistema, Câmera & Fase ---
.export FrameCounter, Game_State, Current_Stage
.export Camera_X, Camera_Lock_X, Stage_Script_Ptr

FrameCounter:     .res 1
Game_State:       .res 1
Current_Stage:    .res 1
Camera_X:         .res 2
Camera_Lock_X:    .res 2
Stage_Script_Ptr: .res 2

Stage_Timer_Frames:   .res 1
Stage_Timer_Sec:      .res 1
Stage_Timer_Min:      .res 1
Stage_Attacks_Total:  .res 2
Stage_Attacks_Landed: .res 2
Stage_Damage_Taken:   .res 2


; --- HUD, Colecionáveis & Game Over ---
.export HUD_Last_Enemy_Ptr, HUD_Dirty_Flag
.export Collectibles_Mask, Collectibles_Count
.export Go_Sign_Timer, Go_Sign_Dirty, Go_Quote_Mode
.export SlowMo_Counter, GameOver_Shown

HUD_Last_Enemy_Ptr: .res 2
HUD_Dirty_Flag:     .res 1
Collectibles_Mask:  .res 2
Collectibles_Count: .res 1
Go_Sign_Timer:      .res 1
Go_Sign_Dirty:      .res 1
Go_Quote_Mode:      .res 1
SlowMo_Counter:     .res 1
GameOver_Shown:     .res 1

; --- Efeitos Visuais & Sequência do Super ---
.export Mosaic_Timer, Mosaic_Level
.export Rave_Mode_Active, Rave_Timer, Rave_Color_Idx
.export Super_Flash_Timer, Super_Intro_Timer, Super_Rave_Timer
.export Techno_Text_Drawn, Britney_VRAM_Loaded, Victory_Summary_Drawn

Mosaic_Timer:        .res 1
Mosaic_Level:        .res 1
Rave_Mode_Active:    .res 1
Rave_Timer:          .res 1
Rave_Color_Idx:      .res 1
Super_Flash_Timer:   .res 1
Super_Intro_Timer:   .res 1
Super_Rave_Timer:    .res 2
Techno_Text_Drawn:   .res 1
Britney_VRAM_Loaded: .res 1
Victory_Summary_Drawn: .res 1 


.export Stage_Max_Camera_X
Stage_Max_Camera_X: .res 2