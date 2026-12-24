; -----------------------------------------------------------------------------
;   File: Main.s (Edicão Elegante & Otimizada - Pipeline de Auto-polling)
;   Description: Displays a sprite movable with the dpad
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     ResetHandler        
.export     NMIHandler
.export HideUnusedOAMSlots
.export StartBossArenaTransition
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
.import LoadBoss1ClubArena, InitAllMeleeCrabs, InitAllWeapons, ResetEnemyBullets, ResetSpecialItems, Stage1_Boss_Script
.import DrawClub32x32Block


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
        bne @RunGameplay
        jsr UpdateBossTransition
        jmp GameLoop

@RunGameplay:
        jsr UpdateFloorHDMA

        ; 2. VERIFICAÇÃO DE ESTADOS DO HERÓI (MORTE / CÂMERA LENTA)
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        beq @DoGameOver
        cmp #STATE_DYING
        beq @DoSlowMo

@NormalGameSpeed:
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
        jsr UpdateAllSpecialItems
        jsr UpdateAllCollisions
        jsr UpdateMiniCrabSwarm
        jsr UpdateAllMediumCrabs        

        ; 4. RENDERIZAÇÃO FINAL (OAMMIRROR)
        ldx #$0000     
        jsr DrawAllBullets
        jsr DrawAllEnemyBullets
        jsr DrawAllActorsSorted
        jsr DrawRaveBritney
        jsr DrawMiniCrabSwarm
        jsr DrawAllSpecialItems
        jsr DrawAllGroundWeapons
        jsr DrawHUDPortraits
        jsr DrawHUDCollectibles
        jsr HideUnusedOAMSlots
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

;-------------------------------------------------------------------------------
;   UpdateGameOverState
;-------------------------------------------------------------------------------
.proc UpdateGameOverState
        lda GameOver_Shown
        bne @WaitStart
        lda #1
        sta GameOver_Shown
        sta HUD_Dirty_Flag

@WaitStart:
        jsr UpdateGameOverMosaic
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @Done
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
        lda Game_State
        cmp #GAME_STATE_MENU
        beq @SkipGameplayNMI

        LDA Game_State
        cmp #GAME_STATE_PLAYING
        beq @RunGameplayNMI
        JMP @SkipGameplayNMI
     
@RunGameplayNMI:
        jsr UpdateBG3HUD
        jsr UpdateGoSignAnim
        jsr UpdateTechnoText
        jsr UpdateRaveBritneyVRAM

        ; 6. Configura HDMA e Color Math para o frame que vai começar
        jsr ApplyEffectsHDMA
        JSR UpdateRaveColorMath
        jsr UpdateClubBGNMI

@SkipGameplayNMI:
        ; --- RESTAURA TODOS OS REGISTRADORES DO GAMELOOP ANTES DO RTI ---
        rep #$30                ; Volta A, X e Y para 16-bit para restaurar os 16 bits completos!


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


.proc StartBossArenaTransition
sep #$20
.a8
stz Boss_Trans_Phase            ; Começa no Fade-Out
lda #$0F
sta Boss_Trans_Fade
lda #GAME_STATE_BOSS_TRANSITION
sta Game_State
rts
.endproc
.proc UpdateBossTransition
sep #$20
rep #$10
.a8
.i16
lda Boss_Trans_Phase
beq @DoFadeOut
cmp #1
beq @DoLoadArena
jmp @DoFadeIn
@DoFadeOut:
lda Boss_Trans_Fade
beq @AdvanceToLoad
dec a
sta Boss_Trans_Fade
sta INIDISP
rts
@AdvanceToLoad:
lda #1
sta Boss_Trans_Phase
rts
@DoLoadArena:
lda #$80                        ; Forced Blank
sta INIDISP
stz NMITIMEN
stz HDMAEN

;Ligue a animação da Boate:
LDA #1
sta Boss_Arena_Active
stz Club_Anim_Timer
stz Club_Anim_Frame

; Trava câmera em tela fixa (X = 0)
stz Camera_X
stz Camera_X + 1
stz Camera_Lock_X
stz Camera_Lock_X + 1
stz Go_Sign_Timer
stz Go_Sign_Dirty
stz Stage_Max_Camera_X
stz Stage_Max_Camera_X + 1
; Limpa entidades da rua e posiciona BigHero na pista
jsr InitAllMeleeCrabs
jsr InitAllWeapons
jsr ResetEnemyBullets
jsr ResetSpecialItems
rep #$20
.a16
lda #40
sta BigHero + BigHeroStruct::X_Pos
lda #.loword(Stage1_Boss_Script)
sta Stage_Script_Ptr
sep #$20
.a8
lda #145
sta BigHero + BigHeroStruct::Y_Pos
lda #1
sta BigHero + BigHeroStruct::Facing
lda #STATE_WALKING
sta BigHero + BigHeroStruct::State
; Carrega cenário da Boate (Céu Rosa + Pista Quadriculada)
jsr LoadBoss1ClubArena
; Esconde sprites antigos da OAMMIRROR
ldx #0
jsr HideUnusedOAMSlots
lda #$00
sta Boss_Trans_Fade
sta INIDISP
lda #2
sta Boss_Trans_Phase
lda #$81
sta NMITIMEN
rts
@DoFadeIn:
lda Boss_Trans_Fade
cmp #$0F
bcs @FinishTransition
inc a
sta Boss_Trans_Fade
sta INIDISP
rts
@FinishTransition:
lda #$0F
sta INIDISP
lda #GAME_STATE_PLAYING
sta Game_State
lda #1
sta HUD_Dirty_Flag
rts
.endproc



.proc UpdateClubBGNMI
        .a8
        .i16
        lda Boss_Arena_Active
        bne @Continue
        jmp @Done

@Continue:
        inc Club_Anim_Timer
        lda Club_Anim_Timer
        cmp #14                         ; Velocidade da batida (~128 BPM)
        bcs @Continue2
        jmp @Done

@Continue2:
        stz Club_Anim_Timer
        lda #$80
        sta VMAINC

        lda Club_Anim_Frame
        eor #$01
        sta Club_Anim_Frame
        beq @Frame0

        ; --- FRAME 1: Globo Brilho 2 ($C8) + Cabeças dos VaderCrabs 1 tile para BAIXO ---
        lda #$C8
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawClub32x32Block

        ; Apaga linha superior das cabeças antigas (Row 10 para lados externos, Row 11 internos)
        ldx #($4000 + (10 * 32) + 0)
        jsr ClearClub4TilesRow
        ldx #($4000 + (10 * 32) + 28)
        jsr ClearClub4TilesRow
        ldx #($4000 + (11 * 32) + 4)
        jsr ClearClub4TilesRow
        ldx #($4000 + (11 * 32) + 24)
        jsr ClearClub4TilesRow

        ; Desenha cabeças 1 tile mais baixas (bate-cabeça!)
        lda #$00
        ldx #($4000 + (11 * 32) + 0)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 28)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 4)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 24)
        jsr DrawClub32x32Block
        rts

@Frame0:
        ; --- FRAME 0: Globo Brilho 1 ($88) + Cabeças dos VaderCrabs na posição NORMAL ---
        lda #$88
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawClub32x32Block

        ; Apaga linha inferior das cabeças abaixadas (Row 14 externos, Row 15 internos)
        ldx #($4000 + (14 * 32) + 0)
        jsr ClearClub4TilesRow
        ldx #($4000 + (14 * 32) + 28)
        jsr ClearClub4TilesRow
        ldx #($4000 + (15 * 32) + 4)
        jsr ClearClub4TilesRow
        ldx #($4000 + (15 * 32) + 24)
        jsr ClearClub4TilesRow

        ; Desenha cabeças na altura original
        lda #$00
        ldx #($4000 + (10 * 32) + 0)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (10 * 32) + 28)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 4)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 24)
        jsr DrawClub32x32Block

@Done:
        rts
.endproc

.proc ClearClub4TilesRow
        .a8
        .i16
        stx VMADDL
        ldy #4
@Loop:
        lda #$FF
        sta VMDATAL
        lda #$10
        sta VMDATAH
        dey
        bne @Loop
        rts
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
.export Techno_Text_Drawn, Britney_VRAM_Loaded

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


; -- transicao para o chefe
.export Boss_Trans_Phase, Boss_Trans_Fade
Boss_Trans_Phase: .res 1     ; 0 = Fade-Out, 1 = Load Arena, 2 = Fade-In
Boss_Trans_Fade:  .res 1     ; Brilho atual ($0F..$00)


.export Stage_Max_Camera_X
Stage_Max_Camera_X: .res 2


;-variáveis de controle da Boate do chefe
.export Boss_Arena_Active, Club_Anim_Timer, Club_Anim_Frame
Boss_Arena_Active: .res 1
Club_Anim_Timer:   .res 1
Club_Anim_Frame:   .res 1
