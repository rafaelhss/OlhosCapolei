; =============================================================================
;   File: StomperCrab.s
;   Description: IA e Fisica de Salto/Terremoto (RapaNuiCrab - Arquetipo Stomper)
;   Project: OlhosCapolei
; =============================================================================

.export     MoveStomperCrab
.export     Screen_Shake_Timer

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Util.inc"

; --- Constantes de Equilibrio do Stomper ---
STOMPER_MIN_DIST_X      = 68        ; Distancia minima X para iniciar salto
STOMPER_MAX_DIST_X      = 140       ; Distancia maxima X para iniciar salto
STOMPER_ALIGN_Y_RANGE   = 12        ; Tolerancia Y para iniciar salto
STOMPER_COOLDOWN_FRAMES = 100       ; Cooldown entre saltos (~1.6s)
STOMPER_MAX_JUMP_HEIGHT_Y = 90

STOMPER_PREP_DURATION   = 45        ; Frames agachado/telegrafando (~0.75s)
STOMPER_PREP_ANIM_SPEED = 15
STOMPER_PREP_MAX_FRAMES = 3

STOMPER_JUMP_FRAMES     = 48        ; Duracao do voo em arco (0..47, ~0.80s)
STOMPER_LAND_RECOVERY   = 16        ; Frames de impacto/recuperacao no chao

STOMPER_SMASH_HALF_W    = 36        ; Raio horizontal da area de esmagamento
STOMPER_SMASH_Y_TOL     = 14        ; Tolerancia vertical no chao ao pousar
STOMPER_SHAKE_DURATION  = 18        ; Duracao do tremor de tela (frames)

.import BigHero
.import FrameCounter
.import Camera_X
.import HUD_Dirty_Flag

; Rotinas compartilhadas do MeleeCrab.s
.import UpdateDyingState
.import UpdatePreSpawnState
.import UpdateSpawningState
.import UpdateWalkAnimation
.import UpdateMeleeCrabGeometry
.import ClampEnemyY

.segment "BSS"
Screen_Shake_Timer: .res 1

.segment "CODE"
; -----------------------------------------------------------------------------
;   MoveStomperCrab - ORQUESTRADOR DA IA DO STOMPER (RAPA NUI CRAB)
;   Entrada: Ponteiro 16-bit da struct em 3,s
; -----------------------------------------------------------------------------
.proc MoveStomperCrab
        rep #$20
        .a16
        lda 3,s
        tay
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @CheckDying
        rts

@CheckDying:
        cmp #STATE_DYING
        bne @CheckPreSpawn
        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        jsr UpdateDyingState
        rts

@CheckPreSpawn:
        cmp #STATE_PRE_SPAWN
        bne @CheckSpawning
        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        jsr UpdatePreSpawnState
        rts

@CheckSpawning:
        cmp #STATE_SPAWNING
        bne @CheckHurt
        jsr UpdateSpawningState
        rts

@CheckHurt:
        lda a:MeleeCrabStruct::HurtTimer, y
        beq @ProcessStomperIA

        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        lda a:MeleeCrabStruct::HurtTimer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::HurtTimer, y
        bne @ApplyKnockback

        lda #0
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        brl @Done
@ApplyKnockback:
        lda a:MeleeCrabStruct::Knockback_Vel_X, y
        beq @DoneHurt
        bmi @KnockLeft

@KnockRight:
        rep #$20
        .a16
        and #$00FF
        clc
        adc a:MeleeCrabStruct::X_Pos, y
        cmp #(WORLD_RIGHT - 48)
        bcc @SaveKnockRight
        lda #(WORLD_RIGHT - 48)
@SaveKnockRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        brl @Done

@KnockLeft:
        eor #$FF
        clc
        adc #1
        rep #$20
        .a16
        and #$00FF
        sta z:DP_TEMP_00
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcs @SaveKnockLeft
        lda #0
@SaveKnockLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
@DoneHurt:
        brl @Done

@ProcessStomperIA:
        ; Decrementa cooldown entre saltos (usando Resting_Timer)
        lda a:MeleeCrabStruct::Resting_Timer, y
        beq @CheckStates
        dec a
        sta a:MeleeCrabStruct::Resting_Timer, y

@CheckStates:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @CheckPreparing
        jsr UpdateStomperJumping
        bra @Done

@CheckPreparing:
        cmp #STATE_PREPARING
        bne @CheckWalking
        jsr UpdateStomperPreparing
        bra @Done

@CheckWalking:
        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        jsr UpdateStomperMovement
        jsr ClampEnemyY

@Done:
        jsr UpdateMeleeCrabGeometry
        rts
.endproc
.proc UpdateStomperMovement
        ; Garante hitbox desligada enquanto caminha
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y

        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24
        sta z:DP_TEMP_00                ; DP_TEMP_00 = Centro X do Stomper

        ; Se acabou de pousar (Resting_Timer > 0), prioriza se afastar do heroi!
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Resting_Timer, y
        beq @NormalEngage

        rep #$20
        .a16
        lda z:DP_TEMP_00
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @AbsRetreatX
        eor #$FFFF
        inc a
@AbsRetreatX:
        cmp #STOMPER_MAX_DIST_X
        bcs @RetreatReached             ; Ja abriu distancia segura -> aguarda cooldown

        ; Ainda perto do heroi: foge para longe dele (se bater na borda direita, foge pra esquerda)
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        bcc @RetreatLeft

        ; Heroi esta a esquerda -> tenta fugir para direita, a menos que ja esteja no limite da tela
        lda Camera_X
        clc
        adc #192
        cmp a:MeleeCrabStruct::X_Pos, y
        bcc @RetreatLeft                ; Encostou na borda direita -> foge para esquerda!
        jmp @WalkRight

@RetreatLeft:
        jmp @WalkLeft

@RetreatReached:
        sep #$20
        .a8
        jmp @FaceHeroAndIdle

@NormalEngage:
        ; 1. Olha na direcao do heroi
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        sep #$20
        .a8
        bcc @FaceRight
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @CheckCamBounds
@FaceRight:
        lda #1
        sta a:MeleeCrabStruct::Facing, y

@CheckCamBounds:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #12
        cmp a:MeleeCrabStruct::X_Pos, y
        bcc @Continue
        jmp @MoveTowardHero
@Continue:
        lda Camera_X
        clc
        adc #196
        cmp a:MeleeCrabStruct::X_Pos, y
        bcs @Continue2
        jmp @MoveTowardHero

@Continue2:
        ; 2. Calcula distancia horizontal absoluta ate o heroi
        lda z:DP_TEMP_00
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @AbsX
        eor #$FFFF
        inc a
@AbsX:
        cmp #STOMPER_MIN_DIST_X
        BCS @CheckMaxDistX
        jmp @MoveAwayFromHero
@CheckMaxDistX:
        cmp #STOMPER_MAX_DIST_X
        bcs @MoveTowardHero

        ; 3. Distancia X ideal! Verifica alinhamento no eixo Y
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        bpl @AbsY
        eor #$FF
        inc a
@AbsY:
        cmp #STOMPER_ALIGN_Y_RANGE
        BCC @StartPreparing
        jmp @AlignYOnly
@StartPreparing:

        ; 4. Entra em PREPARING e TRAVA a posicao atual do Heroi
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #8
        bcs @ClampTargetLeft
        lda #0
@ClampTargetLeft:
        sta a:MeleeCrabStruct::Target_Attack_X, y
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::Y_Pos
        sta a:MeleeCrabStruct::Target_Attack_Y, y

        lda #STATE_PREPARING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        lda #STOMPER_PREP_ANIM_SPEED
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        rts

@FaceHeroAndIdle:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        sep #$20
        .a8
        bcc @IdleFaceRight
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @SetIdle
@IdleFaceRight:
        lda #1
        sta a:MeleeCrabStruct::Facing, y
@SetIdle:
        lda #0
        sta a:MeleeCrabStruct::Anim_Frame, y
        rts

@MoveAwayFromHero:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        bcc @WalkLeft
        bra @WalkRight

@MoveTowardHero:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        bcc @WalkRight
        bra @WalkLeft

@WalkLeft:
        .a16
        lda Camera_X
        clc
        adc #12
        cmp a:MeleeCrabStruct::X_Pos, y
        bcs @AlignYOnly8

        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @AlignYOnly

@WalkRight:
        .a16
        lda Camera_X
        clc
        adc #196
        cmp a:MeleeCrabStruct::X_Pos, y
        bcc @AlignYOnly8

        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #1
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        bra @AlignYOnly

@AlignYOnly8:
        sep #$20
        .a8
@AlignYOnly:
        jsr UpdateWalkAnimation
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp BigHero + BigHeroStruct::Y_Pos
        beq @DoneMove
        bcc @StepDown
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts
@StepDown:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
@DoneMove:
        rts
.endproc
; -----------------------------------------------------------------------------
;   UpdateStomperPreparing - Agacha/telegrafa antes de pular (VULNERAVEL!)
; -----------------------------------------------------------------------------
.proc UpdateStomperPreparing
        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y

        lda a:MeleeCrabStruct::Preparing_Timer, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Preparing_Timer, y
        cmp #STOMPER_PREP_DURATION
        bne @AnimPrep

        ; --- DECOLA! Calcula velocidade fixa X (com sinal) ate Target_Attack_X ---
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_X, y
        bcc @JumpRightSetup

        ; Alvo esta a ESQUERDA (X_Pos >= Target_Attack_X)
        sec
        sbc a:MeleeCrabStruct::Target_Attack_X, y
        sta z:DP_TEMP_00
        sep #$20
        .a8
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        jsr CalcStep48                  ; Retorna passo 1..12 em A (.a8)
        eor #$FF
        inc a                           ; Negativo (-passo) para ir para ESQUERDA
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        bra @FinishTakeoff

@JumpRightSetup:
        ; Alvo esta a DIREITA (X_Pos < Target_Attack_X)
        .a16
        lda a:MeleeCrabStruct::Target_Attack_X, y
        sec
        sbc a:MeleeCrabStruct::X_Pos, y
        sta z:DP_TEMP_00
        sep #$20
        .a8
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        jsr CalcStep48                  ; Positivo (+passo) para ir para DIREITA
        sta a:MeleeCrabStruct::Knockback_Vel_X, y

@FinishTakeoff:
        lda #STATE_ATACKING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y
        lda #1                          ; Spawn_Vel_Y > 0 -> saiu do chao (INVENCIVEL!)
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        rts

@AnimPrep:
        lda a:MeleeCrabStruct::Preparing_Anim_Timer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        bne @Done

        lda #STOMPER_PREP_ANIM_SPEED
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y

        lda a:MeleeCrabStruct::Preparing_Anim_Frame, y
        clc
        adc #1
        cmp #STOMPER_PREP_MAX_FRAMES
        bcc @SavePrepFrame
        lda #(STOMPER_PREP_MAX_FRAMES - 1)
@SavePrepFrame:
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
@Done:
        rts
.endproc

; Helper: divide z:DP_TEMP_00 (16-bit dist) por 48 frames (arredondado, min 1)
.proc CalcStep48
        .a8
        rep #$20
        .a16
        lda z:DP_TEMP_00
        clc
        adc #24                         ; Arredonda para o inteiro mais proximo
        ldx #0
@Loop48:
        cmp #48
        bcc @Done48
        sec
        sbc #48
        inx
        bra @Loop48
@Done48:
        sep #$20
        .a8
        txa
        bne @Ret48
        lda #1
@Ret48:
        rts
.endproc

; -----------------------------------------------------------------------------
;   UpdateStomperJumping - Voo parabolico matematico + Aterrissagem
; -----------------------------------------------------------------------------
.proc UpdateStomperJumping
        LDA a:MeleeCrabStruct::Attacking_Timer, y
        cmp #STOMPER_JUMP_FRAMES
        bcc @InAirFlight
        bne @ExtraFrame
        jmp @TriggerLandingImpact
@ExtraFrame:
        rts


        ; --- FASE 1: NO AR (Frames 0..47) ---
@InAirFlight:
        ; 1. Calcula altura parabolica suave: altura = 56 - ((|t - 24|^2) >> 3)
        lda a:MeleeCrabStruct::Attacking_Timer, y
        sec
        sbc #24
        bpl @AbsD
        eor #$FF
        inc a
@AbsD:
        sta z:DP_TEMP_00
        rep #$20
        .a16
        and #$00FF
        tax
        sta z:DP_TEMP_01
        lda #0
        cpx #0
        beq @SquareDone
@SquareLoop:
        clc
        adc z:DP_TEMP_01
        dex
        bne @SquareLoop
@SquareDone:
        lsr a
        lsr a
        lsr a
        sta z:DP_TEMP_01
        lda #STOMPER_MAX_JUMP_HEIGHT_Y 
        sec
        sbc z:DP_TEMP_01
        bpl @ClampMinHeight
        lda #1
@ClampMinHeight:
        cmp #1
        bcs @SaveArcHeight
        lda #1
@SaveArcHeight:
        sep #$20
        .a8
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y

        ; 2. Aplica velocidade X fixa calculada na decolagem (Knockback_Vel_X)
        lda a:MeleeCrabStruct::Knockback_Vel_X, y
        beq @MoveAirY
        bmi @AirMoveLeft

        ; Move para DIREITA (+vel)
        rep #$20
        .a16
        and #$00FF
        clc
        adc a:MeleeCrabStruct::X_Pos, y
        cmp #(WORLD_RIGHT - 48)
        bcc @SaveAirXRight
        lda #(WORLD_RIGHT - 48)
@SaveAirXRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        bra @MoveAirY

@AirMoveLeft:
        ; Move para ESQUERDA (-vel)
        eor #$FF
        inc a
        rep #$20
        .a16
        and #$00FF
        sta z:DP_TEMP_00
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcs @SaveAirXLeft
        lda #0
@SaveAirXLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8

@MoveAirY:
        ; 3. Aproxima Y_Pos suavemente de Target_Attack_Y (1px a cada 2 frames se preciso)
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_Y, y
        beq @AdvanceAirTimer
        bcc @AirMoveDown
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        bra @AdvanceAirTimer
@AirMoveDown:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y

@AdvanceAirTimer:
        lda a:MeleeCrabStruct::Attacking_Timer, y
        inc a
        sta a:MeleeCrabStruct::Attacking_Timer, y
        rts

        ; --- FASE 2: TOCOU O CHAO! (Frame 48) ---
@TriggerLandingImpact:
        lda #0
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y       ; No chao -> volta a ser vulneravel!
        sta a:MeleeCrabStruct::Knockback_Vel_X, y   ; Zera velocidade do salto
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y

        ; Dispara tremor de tela no NMIHandler
        lda #STOMPER_SHAKE_DURATION
        sta Screen_Shake_Timer

        ; Ativa hitbox de esmagamento localizado ao redor do Stomper
        lda #1
        sta a:MeleeCrabStruct::Hitbox_Active, y

        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24
        sec
        sbc #STOMPER_SMASH_HALF_W
        bcs @SaveSmashX1
        lda #0
@SaveSmashX1:
        sta a:MeleeCrabStruct::Hitbox_X1, y
        clc
        adc #(STOMPER_SMASH_HALF_W * 2)
        sta a:MeleeCrabStruct::Hitbox_X2, y
        sep #$20
        .a8

        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc #STOMPER_SMASH_Y_TOL
        sta a:MeleeCrabStruct::Hitbox_Y1, y
        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #STOMPER_SMASH_Y_TOL
        sta a:MeleeCrabStruct::Hitbox_Y2, y

        ; Vai imediatamente para STATE_WALKING e inicia cooldown para se afastar!
        lda #STOMPER_COOLDOWN_FRAMES
        sta a:MeleeCrabStruct::Resting_Timer, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        RTS
.endproc
