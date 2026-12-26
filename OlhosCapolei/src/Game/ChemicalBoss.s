; -----------------------------------------------------------------------------
;   File: ChemicalBoss.s (Etapa 2: Entrada + Perseguição alternada por metade)
; -----------------------------------------------------------------------------

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "PPU.inc"
.include "BigHero.inc"
.include "BossArena.inc"
.INCLUDE "ChemicalBoss.inc"
.INCLUDE "BossArena.inc"



.import BigHero
.import Boss_Arena_Active
.import StartBossVictory, UpdateBossVictory
.import Current_Stage


.segment "RODATA"
Boss_OAM_Hi_Byte:
        .repeat 32, I
            .byte I, I, I, I
        .endrep

Boss_OAM_Hi_Shift:
        .repeat 32
            .byte 0, 2, 4, 6
        .endrep

Boss_OAM_Hi_Clear:
        .repeat 32
            .byte %11111100, %11110011, %11001111, %00111111
        .endrep

Boss_OAM_Hi_Lut:
        .byte $00, $01, $00, $00
        .byte $00, $04, $00, $00
        .byte $00, $10, $00, $00
        .byte $00, $40, $00, $00



Boss_Lego_Table:
        .word Boss_Lego_Frame0
        .word Boss_Lego_Frame1
        .word Boss_Lego_Frame2
        .word Boss_Lego_Frame3

; Estágio 0 (frames 0..19): Peças do robô explodindo para fora no ar
Boss_Lego_Frame0:
        .byte $00, <-12,  10, $31   ; Antena esquerda voando para cima/esquerda
        .byte $06,   60,  10, $31   ; Antena direita voando para cima/direita
        .byte $02,    8,  20, $31   ; Cabeça topo esq
        .byte $04,   40,  20, $31   ; Cabeça topo dir
        .byte $22,    4,  44, $71   ; Olho/boca esq girando
        .byte $24,   44,  44, $71   ; Olho/boca dir girando
        .byte $40,  <-8,  64, $31   ; Ombro esq
        .byte $46,   56,  64, $31   ; Ombro dir
        .byte $62,   12,  76, $B1   ; Peito esq invertido
        .byte $64,   36,  76, $B1   ; Peito dir invertido
        .byte $A2,    0,  96, $31   ; Perna esq
        .byte $E4,   48,  96, $31   ; Pé dir
        .byte $FF

; Estágio 1 (frames 20..23): Primeiro impacto das peças no chão (Y ~ 104..116)
Boss_Lego_Frame1:
        .byte $00, <-20,  98, $B1
        .byte $06,   68,  98, $B1
        .byte $02,    0, 106, $31
        .byte $04,   48, 106, $31
        .byte $22,  <-8, 112, $71
        .byte $24,   56, 112, $71
        .byte $40, <-16, 114, $31
        .byte $46,   64, 114, $31
        .byte $62,   12, 110, $31
        .byte $64,   36, 110, $31
        .byte $A2,    4, 116, $71
        .byte $E4,   44, 116, $71
        .byte $FF

; Estágio 2 (frames 24..27): Pequeno quique no chão (Y ~ 96..108)
Boss_Lego_Frame2:
        .byte $00, <-24,  92, $71
        .byte $06,   72,  92, $71
        .byte $02,  <-2, 100, $B1
        .byte $04,   50, 100, $B1
        .byte $22, <-10, 106, $31
        .byte $24,   58, 106, $31
        .byte $40, <-18, 108, $71
        .byte $46,   66, 108, $71
        .byte $62,   14, 104, $B1
        .byte $64,   34, 104, $B1
        .byte $A2,    2, 110, $31
        .byte $E4,   46, 110, $31
        .byte $FF

; Estágio 3 (frames 28..71): Peças espalhadas paradas no chão da boate (Y = 112..116)
Boss_Lego_Frame3:
        .byte $00, <-26, 114, $B1
        .byte $06,   74, 114, $B1
        .byte $02,  <-4, 114, $31
        .byte $04,   52, 114, $31
        .byte $22, <-12, 116, $71
        .byte $24,   60, 116, $71
        .byte $40, <-20, 116, $31
        .byte $46,   68, 116, $31
        .byte $62,   14, 114, $31
        .byte $64,   34, 114, $31
        .byte $A2,    2, 116, $71
        .byte $E4,   46, 116, $71
        .byte $FF



.segment "BSS"
ChemicalBoss1:    .tag ChemicalBossStruct
ChemicalBoss2:    .tag ChemicalBossStruct

Boss_OAM_Ptr:     .res 2
Boss_Curr_Ptr:    .res 2
Boss_Draw_X:      .res 2
Boss_Draw_Y:      .res 2
Boss_Draw_Attr:   .res 1
Boss_Sprite_Tile: .res 1
Boss_High_Bits:   .res 1



.segment "CODE"

.proc InitChemicalBosses
        PHP
        sep #$20
        rep #$10
        .a8
        .i16

        lda Current_Stage
        cmp #STAGE_2
        bne @ContinueInit
        plp
        rts

@ContinueInit:

        ldx #0
@ClearLoop:
        stz ChemicalBoss1, x
        inx
        cpx #64
        BCC @ClearLoop
        

        LDA #BOSS_DEFAULT_SPEED_SKIP
        sta ChemicalBoss1 + ChemicalBossStruct::Speed_Skip
        sta ChemicalBoss2 + ChemicalBossStruct::Speed_Skip


        ; Robô 1 (Esquerdo: -64 -> 0)
        lda #BOSS_STATE_ENTERING
        sta ChemicalBoss1 + ChemicalBossStruct::State
        lda #0
        sta ChemicalBoss1 + ChemicalBossStruct::Side
        lda #BOSS_MAX_HP
        sta ChemicalBoss1 + ChemicalBossStruct::HP

        rep #$20
        .a16
        lda #BOSS_LEFT_START_X
        sta ChemicalBoss1 + ChemicalBossStruct::X_Pos
        lda #BOSS_POST_Y
        sta ChemicalBoss1 + ChemicalBossStruct::Y_Pos
        sep #$20
        .a8

        ; Robô 2 (Direito: 256 -> 192)
        lda #BOSS_STATE_ENTERING
        sta ChemicalBoss2 + ChemicalBossStruct::State
        lda #1
        sta ChemicalBoss2 + ChemicalBossStruct::Side
        lda #BOSS_MAX_HP
        sta ChemicalBoss2 + ChemicalBossStruct::HP

        rep #$20
        .a16
        lda #BOSS_RIGHT_START_X
        sta ChemicalBoss2 + ChemicalBossStruct::X_Pos
        lda #BOSS_POST_Y
        sta ChemicalBoss2 + ChemicalBossStruct::Y_Pos
        sep #$20
        .a8

        plp
        rts
.endproc


.proc UpdateChemicalBosses
        .a8
        .i16
        lda Boss_Arena_Active
        beq @Done
        lda Current_Stage
        cmp #STAGE_2
        beq @Done

        ldx #.loword(ChemicalBoss1)
        jsr UpdateSingleChemicalBoss

        ldx #.loword(ChemicalBoss2)
        jsr UpdateSingleChemicalBoss

        ; Se ambos os robos terminaram a morte LEGO (BOSS_STATE_DEAD), inicia vitoria!
        lda ChemicalBoss1 + ChemicalBossStruct::State
        cmp #BOSS_STATE_DEAD
        bne @Done
        lda ChemicalBoss2 + ChemicalBossStruct::State
        cmp #BOSS_STATE_DEAD
        bne @Done

        jsr StartBossVictory
@Done:
        rts
.endproc


.proc UpdateSingleChemicalBoss
        .a8
        .i16
        lda a:ChemicalBossStruct::State, x
        beq @Done
        cmp #BOSS_STATE_DEAD
        beq @Done
        cmp #BOSS_STATE_DYING
        bne @CheckHurtTimer
        jmp @DoDying

@CheckHurtTimer:
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @CheckSpeedGate
        dec a
        sta a:ChemicalBossStruct::Hurt_Timer, x

@CheckSpeedGate:
        ; Checa cadência de movimento individual do robô (Speed_Skip == 0 -> nunca pula)
        lda a:ChemicalBossStruct::Speed_Skip, x
        beq @ActiveState
        inc a:ChemicalBossStruct::Speed_Timer, x
        cmp a:ChemicalBossStruct::Speed_Timer, x
        beq @ResetSpeedAndSkip
        bcs @ActiveState

@ResetSpeedAndSkip:
        stz a:ChemicalBossStruct::Speed_Timer, x
@Done:
        rts


@ActiveState:
        lda a:ChemicalBossStruct::State, x
        cmp #BOSS_STATE_ENTERING
        beq @DoEntering


        ; Verifica em qual metade da tela está o centro do BigHero (X + 16)
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #16
        cmp #BOSS_HALF_SPLIT_X
        sep #$20
        .a8
        bcs @HeroIsOnRight

        ; Herói na ESQUERDA (< 128)
        lda a:ChemicalBossStruct::Side, x
        beq @SetChasingState
        bra @SetIdleCornerState

@HeroIsOnRight:
        ; Herói na DIREITA (>= 128)
        lda a:ChemicalBossStruct::Side, x
        bne @SetChasingState

@SetIdleCornerState:
        lda #BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        jmp @DoIdleCorner

@SetChasingState:
        lda #BOSS_STATE_CHASING
        sta a:ChemicalBossStruct::State, x
        jmp @DoChasing

@DoEntering:
        jsr StepBossLegAnim
        lda a:ChemicalBossStruct::Side, x
        bne @EnterRight

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        inc a
        sta a:ChemicalBossStruct::X_Pos, x
        bmi @EnteringDone
        lda #BOSS_LEFT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::Anim_Frame, x
        stz a:ChemicalBossStruct::Anim_Timer, x
        rts

@EnterRight:
        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        dec a
        sta a:ChemicalBossStruct::X_Pos, x
        cmp #BOSS_RIGHT_POST_X
        beq @EnterRightArrived
        bcs @EnteringDone
@EnterRightArrived:
        lda #BOSS_RIGHT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::Anim_Frame, x
        stz a:ChemicalBossStruct::Anim_Timer, x
        rts

@EnteringDone:
        sep #$20
        .a8
        rts
@DoIdleCorner:
        stz z:DP_TEMP_00                ; 0 = já está parado no posto, 1 = ainda andando

        lda a:ChemicalBossStruct::Side, x
        bne @RetreatXRight

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        cmp #BOSS_LEFT_POST_X
        beq @RetreatY
        inc z:DP_TEMP_00
        bcc @RetreatXLeftInc
        dec a
        bra @StoreRetreatX
@RetreatXLeftInc:
        inc a
        bra @StoreRetreatX

@RetreatXRight:
        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        cmp #BOSS_RIGHT_POST_X
        beq @RetreatY
        inc z:DP_TEMP_00
        bcs @RetreatXRightDec
        inc a
        bra @StoreRetreatX
@RetreatXRightDec:
        dec a

@StoreRetreatX:
        sta a:ChemicalBossStruct::X_Pos, x

@RetreatY:
        .a16
        lda a:ChemicalBossStruct::Y_Pos, x
        cmp #BOSS_POST_Y
        beq @CheckIfArrivedPost
        inc z:DP_TEMP_00
        bcs @RetreatYUp
        inc a
        bra @StoreRetreatY
@RetreatYUp:
        dec a
@StoreRetreatY:
        sta a:ChemicalBossStruct::Y_Pos, x

@CheckIfArrivedPost:
        sep #$20
        .a8
        lda z:DP_TEMP_00
        beq @StopLegsAtPost
        jsr StepBossLegAnim
        rts

@StopLegsAtPost:
        stz a:ChemicalBossStruct::Anim_Frame, x
        stz a:ChemicalBossStruct::Anim_Timer, x
        rts

@DoChasing:
        jsr StepBossLegAnim

        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #16
        bpl @ClampMinX
        lda #0
@ClampMinX:
        sta z:DP_TEMP_06_WORD

        sep #$20
        .a8
        lda a:ChemicalBossStruct::Side, x
        bne @ClampRightTerritory

        ; Robô Esquerdo: máximo X = 64 (64 + 64 = 128)
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        cmp #64
        bcc @MoveTowardTargetX
        lda #64
        sta z:DP_TEMP_06_WORD
        bra @MoveTowardTargetX

@ClampRightTerritory:
        ; Robô Direito: entre X = 128 e X = 192
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        cmp #128
        bcs @CheckMaxRightX
        lda #128
        sta z:DP_TEMP_06_WORD
@CheckMaxRightX:
        cmp #192
        bcc @MoveTowardTargetX
        lda #192
        sta z:DP_TEMP_06_WORD

@MoveTowardTargetX:
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        cmp z:DP_TEMP_06_WORD
        beq @MoveTowardTargetY
        bcc @StepRightX
        dec a
        sta a:ChemicalBossStruct::X_Pos, x
        bra @MoveTowardTargetY
@StepRightX:
        inc a
        sta a:ChemicalBossStruct::X_Pos, x

@MoveTowardTargetY:
        .a16
        lda BigHero + BigHeroStruct::Y_Pos
        and #$00FF
        sec
        sbc #64
        cmp #BOSS_MIN_Y
        bcs @CheckMaxY
        lda #BOSS_MIN_Y
@CheckMaxY:
        cmp #BOSS_MAX_Y
        bcc @ApplyChaseY
        lda #BOSS_MAX_Y
@ApplyChaseY:
        sta z:DP_TEMP_06_WORD

        lda a:ChemicalBossStruct::Y_Pos, x
        cmp z:DP_TEMP_06_WORD
        beq @DoneChasing
        bcc @StepDownY
        dec a
        sta a:ChemicalBossStruct::Y_Pos, x
        bra @DoneChasing
@StepDownY:
        inc a
        sta a:ChemicalBossStruct::Y_Pos, x

@DoneChasing:
        sep #$20
        .a8
        RTS
        
@DoDying:
        .a8
        lda a:ChemicalBossStruct::State_Timer, x
        inc a
        sta a:ChemicalBossStruct::State_Timer, x
        cmp #BOSS_DYING_DURATION
        bcc @UpdateDyingStage

        lda #BOSS_STATE_DEAD
        sta a:ChemicalBossStruct::State, x
        rts

@UpdateDyingStage:
        lda a:ChemicalBossStruct::State_Timer, x
        cmp #20
        bcc @DyingStage0
        cmp #24
        bcc @DyingStage1
        cmp #28
        bcc @DyingStage2
        lda #3
        sta a:ChemicalBossStruct::Anim_Frame, x
        rts
@DyingStage0:
        lda #0
        sta a:ChemicalBossStruct::Anim_Frame, x
        rts
@DyingStage1:
        lda #1
        sta a:ChemicalBossStruct::Anim_Frame, x
        rts
@DyingStage2:
        lda #2
        sta a:ChemicalBossStruct::Anim_Frame, x
        rts

.endproc

.proc StepBossLegAnim
        .a8
        .i16
        inc a:ChemicalBossStruct::Anim_Timer, x
        lda a:ChemicalBossStruct::Anim_Timer, x
        cmp #10
        bcc @Done
        stz a:ChemicalBossStruct::Anim_Timer, x
        lda a:ChemicalBossStruct::Anim_Frame, x
        eor #$01
        sta a:ChemicalBossStruct::Anim_Frame, x
@Done:
        rts
.endproc

; =============================================================================
;   DrawChemicalBosses (100% sprites 16x16 + LUT O(1))
; =============================================================================
.proc DrawChemicalBosses
        .a8
        .i16
        lda Boss_Arena_Active
        beq @Exit
        lda Current_Stage
        cmp #STAGE_2
        BEQ @Exit
        
        stx Boss_OAM_Ptr

        ldx #.loword(ChemicalBoss1)
        jsr DrawSingleChemicalBoss
        ldx #.loword(ChemicalBoss2)
        jsr DrawSingleChemicalBoss

        ldx Boss_OAM_Ptr
@Exit:
        rts
.endproc
.proc DrawSingleChemicalBoss
        .a8
        .i16
        stx Boss_Curr_Ptr

        LDA a:ChemicalBossStruct::State, x
        beq @SkipDraw
        cmp #BOSS_STATE_DEAD
        beq @SkipDraw
        cmp #BOSS_STATE_DYING
        bne @CheckHurtFlicker

        ; Nos últimos 12 frames da morte LEGO (60..71), pisca antes de sumir
        lda a:ChemicalBossStruct::State_Timer, x
        cmp #60
        bcc @DrawDyingLego
        and #%00000001
        beq @SkipDraw
@DrawDyingLego:
        jmp DrawBossDyingLego

@CheckHurtFlicker:
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @IsVisible
        and #%00000001
        beq @SkipDraw
        bra @IsVisible

@SkipDraw:
        rts


@IsVisible:
        lda #$31 ; atributos
        sta Boss_Draw_Attr

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        sta Boss_Draw_X
        lda a:ChemicalBossStruct::Y_Pos, x
        sta Boss_Draw_Y
        sep #$20
        .a8

        ; --- LINHA 0 (Y+0): Antenas ($00, $06) + Topo da Cabeça ($02, $04) ---
        lda #$00
        ldx #0
        ldy #0
        jsr EmitBossPart16x16

        lda #$02
        ldx #16
        ldy #0
        jsr EmitBossPart16x16

        lda #$04
        ldx #32
        ldy #0
        jsr EmitBossPart16x16

        lda #$06
        ldx #48
        ldy #0
        jsr EmitBossPart16x16

        ; --- LINHA 1 (Y+16): Base da Cabeça ($22, $24) ---
        lda #$22
        ldx #16
        ldy #16
        jsr EmitBossPart16x16

        lda #$24
        ldx #32
        ldy #16
        jsr EmitBossPart16x16

        ; --- LINHA 2 (Y+32): Ombros e Peito Superior ($40, $42, $44, $46) ---
        lda #$40
        ldx #0
        ldy #32
        jsr EmitBossPart16x16

        lda #$42
        ldx #16
        ldy #32
        jsr EmitBossPart16x16

        lda #$44
        ldx #32
        ldy #32
        jsr EmitBossPart16x16

        lda #$46
        ldx #48
        ldy #32
        jsr EmitBossPart16x16

        ; --- LINHA 3 (Y+48): Braços e Tronco Médio ($60, $62, $64, $66) ---
        lda #$60
        ldx #0
        ldy #48
        jsr EmitBossPart16x16

        lda #$62
        ldx #16
        ldy #48
        jsr EmitBossPart16x16

        lda #$64
        ldx #32
        ldy #48
        jsr EmitBossPart16x16

        lda #$66
        ldx #48
        ldy #48
        jsr EmitBossPart16x16

        ; --- LINHA 4 (Y+64): Mãos e Cintura ($80, $82, $84, $86) ---
        lda #$80
        ldx #0
        ldy #64
        jsr EmitBossPart16x16

        lda #$82
        ldx #16
        ldy #64
        jsr EmitBossPart16x16

        lda #$84
        ldx #32
        ldy #64
        jsr EmitBossPart16x16

        lda #$86
        ldx #48
        ldy #64
        jsr EmitBossPart16x16

        ; --- LINHA 5 (Y+80): Pontas das Mãos ($A0, $A6) ---
        lda #$A0
        ldx #0
        ldy #80
        jsr EmitBossPart16x16

        lda #$A6
        ldx #48
        ldy #80
        jsr EmitBossPart16x16

        ; --- PERNAS (16x16) ---
        ldx Boss_Curr_Ptr
        lda a:ChemicalBossStruct::Anim_Frame, x
        bne @LeftRaised

        lda a:ChemicalBossStruct::State, x
        cmp #BOSS_STATE_IDLE_CORNER
        bne @WalkFrame0
        lda a:ChemicalBossStruct::Anim_Timer, x
        beq @BothLegsGrounded

@WalkFrame0:
        jsr DrawLeftLegGrounded
        jsr DrawRightLegRaised
        rts

@LeftRaised:
        jsr DrawLeftLegRaised
        jsr DrawRightLegGrounded
        rts

@BothLegsGrounded:
        jsr DrawLeftLegGrounded
        jsr DrawRightLegGrounded
        rts
.endproc
.proc EmitBossPart16x16
        .a8
        .i16
        sta Boss_Sprite_Tile
        rep #$20
        .a16
        txa
        clc
        adc Boss_Draw_X
        sta z:DP_TEMP_00

        tya
        clc
        adc Boss_Draw_Y
        sta z:DP_TEMP_02
        sep #$20
        .a8
        jsr EmitBossOAMSprite16
        rts
.endproc

.proc DrawBossDyingLego
        .a8
        .i16
        lda #$31
        sta Boss_Draw_Attr

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        sta Boss_Draw_X
        lda a:ChemicalBossStruct::Y_Pos, x
        sta Boss_Draw_Y
        sep #$20
        .a8

        lda a:ChemicalBossStruct::Anim_Frame, x
        asl a
        tay
        rep #$20
        .a16
        lda a:Boss_Lego_Table, y
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ldy #0
@LegoLoop:
        lda (DP_TEMP_06_WORD), y
        cmp #$FF
        beq @LegoDone
        sta Boss_Sprite_Tile
        iny
        lda (DP_TEMP_06_WORD), y
        sta z:DP_TEMP_00                ; Offset X (8-bit temporario seguro)
        iny
        lda (DP_TEMP_06_WORD), y
        sta z:DP_TEMP_02                ; Offset Y (8-bit temporario seguro)
        iny
        lda (DP_TEMP_06_WORD), y
        sta Boss_Draw_Attr
        iny
        phy

        ; Extensão de sinal X (8-bit -> 16-bit) usando DP_TEMP_00
        rep #$20
        .a16
        lda z:DP_TEMP_00
        and #$00FF
        cmp #$0080
        bcc @PosX
        ora #$FF00
@PosX:
        clc
        adc Boss_Draw_X
        sta z:DP_TEMP_00

        ; Extensão de sinal Y (8-bit -> 16-bit) usando DP_TEMP_02
        lda z:DP_TEMP_02
        and #$00FF
        cmp #$0080
        bcc @PosY
        ora #$FF00
@PosY:
        clc
        adc Boss_Draw_Y
        sta z:DP_TEMP_02
        sep #$20
        .a8

        jsr EmitBossOAMSprite16
        ply
        bra @LegoLoop
@LegoDone:
        rts

.endproc


.proc DrawLeftLegGrounded
        .a8
        .i16
        lda #$A2
        ldx #16
        ldy #80
        jsr EmitBossPart16x16

        lda #$C2
        ldx #16
        ldy #96
        jsr EmitBossPart16x16

        lda #$E2
        ldx #16
        ldy #112
        jsr EmitBossPart16x16
        rts
.endproc

.proc DrawLeftLegRaised
        .a8
        .i16
        lda #$88
        ldx #16
        ldy #80
        jsr EmitBossPart16x16

        lda #$A8
        ldx #16
        ldy #96
        jsr EmitBossPart16x16

        lda #$C8
        ldx #16
        ldy #112
        jsr EmitBossPart16x16
        rts
.endproc


.proc DrawRightLegGrounded
        .a8
        .i16
        lda #$A4
        ldx #32
        ldy #80
        jsr EmitBossPart16x16

        lda #$C4
        ldx #32
        ldy #96
        jsr EmitBossPart16x16

        lda #$E4
        ldx #32
        ldy #112
        jsr EmitBossPart16x16
        rts
.endproc

.proc DrawRightLegRaised
        .a8
        .i16
        lda Boss_Draw_Attr
        pha
        eor #$40
        sta Boss_Draw_Attr

        lda #$88
        ldx #32
        ldy #80
        jsr EmitBossPart16x16

        lda #$A8
        ldx #32
        ldy #96
        jsr EmitBossPart16x16

        lda #$C8
        ldx #32
        ldy #112
        jsr EmitBossPart16x16

        pla
        sta Boss_Draw_Attr
        rts
.endproc

.proc EmitBossOAMSprite16
        .a8
        .i16
        rep #$20
        .a16
        lda Boss_OAM_Ptr
        cmp #$0200
        bcc @CheckYBounds
        sep #$20
        .a8
        rts

@CheckYBounds:
        .a16
        lda z:DP_TEMP_02
        cmp #$FFF0
        bcs @CheckXBounds
        cmp #224
        bcs @SkipSprite

@CheckXBounds:
        .a16
        lda z:DP_TEMP_00
        cmp #$FFF0
        bcs @WriteMainOAM
        cmp #256
        bcs @SkipSprite

@WriteMainOAM:
        ldx Boss_OAM_Ptr
        sep #$20
        .a8
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        lda z:DP_TEMP_02
        sta OAMMIRROR + 1, x
        lda Boss_Sprite_Tile
        sta OAMMIRROR + 2, x
        lda Boss_Draw_Attr
        sta OAMMIRROR + 3, x

        lda #0
        ldy z:DP_TEMP_00
        bpl @NoXSign
        lda #$01
@NoXSign:
        sta Boss_High_Bits

        rep #$20
        .a16
        lda Boss_OAM_Ptr
        lsr a
        lsr a
        tay
        inc a
        asl a
        asl a
        sta Boss_OAM_Ptr
        sep #$20
        .a8

        lda a:Boss_OAM_Hi_Shift, y
        ora Boss_High_Bits
        tax
        lda a:Boss_OAM_Hi_Lut, x
        sta Boss_High_Bits

        lda a:Boss_OAM_Hi_Byte, y
        rep #$20
        .a16
        and #$00FF
        clc
        adc #$0200
        tax
        sep #$20
        .a8

        lda OAMMIRROR, x
        and a:Boss_OAM_Hi_Clear, y
        ora Boss_High_Bits
        sta OAMMIRROR, x
        rts

@SkipSprite:
        sep #$20
        .a8
        rts
.endproc

