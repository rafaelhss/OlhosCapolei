; -----------------------------------------------------------------------------
;   File: Altern8Boss.s (Refatorado para ROM4: BOSS2_DATA + BOSS2_CODE, JSL/RTL)
; -----------------------------------------------------------------------------

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "PPU.inc"
.include "BigHero.inc"
.include "BossArena.inc"
.INCLUDE "Weapon2.inc"
.include "Altern8Boss.inc"

.export InitAltern8Boss
.export UpdateAltern8Boss
.export DrawAltern8Boss
.export CheckAltern8BossCollisions

.import BigHero
.import Boss_Arena_Active
.import StartBossVictory
.import Current_Stage
.import Stage_Attacks_Landed




; =============================================================================
;   TABELAS EM ROM4 (BOSS2_DATA - Banco $04)
; =============================================================================
.segment "BOSS2_DATA"

Altern8_OAM_Hi_Byte:
        .repeat 32, I
            .byte I, I, I, I
        .endrep

Altern8_OAM_Hi_Shift:
        .repeat 32
            .byte 0, 2, 4, 6
        .endrep

Altern8_OAM_Hi_Clear:
        .repeat 32
            .byte %11111100, %11110011, %11001111, %00111111
        .endrep

Altern8_OAM_Hi_Lut:
        .byte $00, $01, $00, $00
        .byte $00, $04, $00, $00
        .byte $00, $10, $00, $00
        .byte $00, $40, $00, $00

Altern8_Lego_Table:
        .addr Altern8_Lego_Frame0
        .addr Altern8_Lego_Frame1
        .addr Altern8_Lego_Frame2
        .addr Altern8_Lego_Frame3

Altern8_Lego_Frame0:
        .byte $00, <-12,  10, $31
        .byte $06,   60,  10, $31
        .byte $02,    8,  20, $31
        .byte $04,   40,  20, $31
        .byte $22,    4,  44, $71
        .byte $24,   44,  44, $71
        .byte $40,  <-8,  64, $31
        .byte $46,   56,  64, $31
        .byte $62,   12,  76, $B1
        .byte $64,   36,  76, $B1
        .byte $A2,    0,  96, $31
        .byte $E4,   48,  96, $31
        .byte $FF

Altern8_Lego_Frame1:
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

Altern8_Lego_Frame2:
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

Altern8_Lego_Frame3:
        .byte $00, <-26, 114, $B1
        .byte $06,   74, 114, $B1
        .byte $02,  <-4, 114, $31
        .byte $04,   52, 114, $31
        .byte $22, <-12, 116, $31
        .byte $24,   60, 116, $31
        .byte $40, <-20, 116, $31
        .byte $46,   68, 116, $31
        .byte $62,   14, 114, $31
        .byte $64,   34, 114, $31
        .byte $A2,    2, 116, $71
        .byte $E4,   46, 116, $71
        .byte $FF

; =============================================================================
;   VARIÁVEIS EM WRAM (BSS)
; =============================================================================
.segment "BSS"
Altern8Boss1:        .tag ChemicalBossStruct
Altern8Boss2:        .tag ChemicalBossStruct

Altern8_OAM_Ptr:     .res 2
Altern8_Curr_Ptr:    .res 2
Altern8_Draw_X:      .res 2
Altern8_Draw_Y:      .res 2
Altern8_Draw_Attr:   .res 1
Altern8_Sprite_Tile: .res 1
Altern8_High_Bits:   .res 1

; =============================================================================
;   CÓDIGO EM ROM4 (BOSS2_CODE - Banco $04)
; =============================================================================
.segment "BOSS2_CODE"

.proc InitAltern8Boss
        php
        phb
        sep #$20
        rep #$10
        .a8
        .i16

        lda #^InitAltern8Boss
        pha
        plb

        lda Current_Stage
        cmp #STAGE_2
        beq @ContinueInit
        plb
        plp
        rtl

@ContinueInit:
        ldx #0
@ClearLoop:
        stz Altern8Boss1, x
        inx
        cpx #64
        bcc @ClearLoop

        
        ; Instância 1 (Esquerdo: -64 -> 0)
        lda #ALTERN8_BOSS_STATE_ENTERING
        sta Altern8Boss1 + ChemicalBossStruct::State
        lda #0
        sta Altern8Boss1 + ChemicalBossStruct::Side
        lda #ALTERN8_BOSS_MAX_HP
        sta Altern8Boss1 + ChemicalBossStruct::HP

        rep #$20
        .a16
        lda #ALTERN8_BOSS_LEFT_START_X
        sta Altern8Boss1 + ChemicalBossStruct::X_Pos
        lda #ALTERN8_BOSS_POST_Y
        sta Altern8Boss1 + ChemicalBossStruct::Y_Pos
        sep #$20
        .a8

        ; Instância 2 (Direito: 256 -> 192)
        lda #ALTERN8_BOSS_STATE_ENTERING
        sta Altern8Boss2 + ChemicalBossStruct::State
        lda #1
        sta Altern8Boss2 + ChemicalBossStruct::Side
        lda #ALTERN8_BOSS_MAX_HP
        sta Altern8Boss2 + ChemicalBossStruct::HP

        rep #$20
        .a16
        lda #ALTERN8_BOSS_RIGHT_START_X
        sta Altern8Boss2 + ChemicalBossStruct::X_Pos
        lda #ALTERN8_BOSS_POST_Y
        sta Altern8Boss2 + ChemicalBossStruct::Y_Pos
        sep #$20
        .a8


        plb
        plp
        rtl
.endproc

.proc UpdateAltern8Boss
        .a8
        .i16
        phb
        lda #^UpdateAltern8Boss
        pha
        plb

        lda Boss_Arena_Active
        beq @Done
        lda Current_Stage
        cmp #STAGE_2
        bne @Done

        ldx #.loword(Altern8Boss1)
        jsr UpdateSingleAltern8Boss

        ldx #.loword(Altern8Boss2)
        jsr UpdateSingleAltern8Boss

        LDA Altern8Boss1 + ChemicalBossStruct::State
        cmp #ALTERN8_BOSS_STATE_DEAD
        bne @Done
        lda Altern8Boss2 + ChemicalBossStruct::State
        cmp #ALTERN8_BOSS_STATE_DEAD
        bne @Done

        ; Restaura DBR=$00 antes de chamar StartBossVictory na ROM0
        lda #$00
        pha
        plb
        jsl StartBossVictory
@Done:
        plb
        rtl
.endproc

.proc CheckAltern8BossCollisions
        .a8
        .i16
        phb
        lda #^CheckAltern8BossCollisions
        pha
        plb

        lda Boss_Arena_Active
        beq @Done

        ldy #0
@WeaponLoop:
        cpy #(WEAPON_POOL_COUNT * 2)
        bcs @Done

        rep #$20
        .a16
        tyx
        lda f:Weapon_Pool, x
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ldx z:DP_TEMP_06_WORD

        ; Filtra apenas CHAIN ou WOOD
        lda a:WeaponStruct::Weapon_ID, x
        cmp #WEAPON_ID_CHAIN
        beq @CheckEquippedMelee
        cmp #WEAPON_ID_WOOD
        bne @NextWeapon

@CheckEquippedMelee:
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_EQUIPPED
        bne @NextWeapon

        ; Só acerta durante o Frame 1 (janela ativa de dano)
        lda a:WeaponStruct::Hitbox_Active, x
        beq @NextWeapon

        phy
        ldx #.loword(Altern8Boss1)
        jsr CheckSingleAltern8MeleeHit
        ldx #.loword(Altern8Boss2)
        jsr CheckSingleAltern8MeleeHit
        ply

@NextWeapon:
        iny
        iny
        bra @WeaponLoop

@Done:
        plb
        rtl
.endproc

.proc CheckSingleAltern8MeleeHit
        .a8
        .i16
        lda a:ChemicalBossStruct::State, x
        beq @EarlyExit
        cmp #ALTERN8_BOSS_STATE_DYING
        beq @EarlyExit
        cmp #ALTERN8_BOSS_STATE_DEAD
        beq @EarlyExit
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @CheckHitbox
@EarlyExit:
        rts

@CheckHitbox:
        stx z:DP_TEMP_08
        ldy z:DP_TEMP_06_WORD

        rep #$20
        .a16
        ; Boss X1 (X+8) < Weapon Hitbox_X2
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #8
        cmp a:WeaponStruct::Hitbox_X2, y
        bcs @NoHit16

        ; Boss X2 (X+56) > Weapon Hitbox_X1
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #56
        cmp a:WeaponStruct::Hitbox_X1, y
        bcc @NoHit16
        beq @NoHit16

        ; Boss Y1 (Y+16) < Weapon Hitbox_Y2
        lda a:WeaponStruct::Hitbox_Y2, y
        and #$00FF
        sta z:DP_TEMP_00
        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_00
        bcs @NoHit16

        ; Boss Y2 (Y+124) > Weapon Hitbox_Y1
        lda a:WeaponStruct::Hitbox_Y1, y
        and #$00FF
        sta z:DP_TEMP_00
        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #124
        cmp z:DP_TEMP_00
        bcc @NoHit16
        beq @NoHit16

        ; --- ACERTOU COM CHAIN OU WOOD! ---
        inc Stage_Attacks_Landed
        sep #$20
        .a8
        ldx z:DP_TEMP_08
        jsr ApplyAltern8BossDamage
        rts

@NoHit16:
        sep #$20
        .a8
        rts
.endproc

.proc ApplyAltern8BossDamage
        .a8
        .i16
        lda #ALTERN8_BOSS_HURT_DURATION
        sta a:ChemicalBossStruct::Hurt_Timer, x

        lda a:ChemicalBossStruct::HP, x
        sec
        sbc #1
        bcs @StoreHP
        lda #0
@StoreHP:
        sta a:ChemicalBossStruct::HP, x
        bne @Done

        lda #ALTERN8_BOSS_STATE_DYING
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::State_Timer, x
@Done:
        rts
.endproc


.proc UpdateSingleAltern8Boss
        .a8
        .i16
        lda a:ChemicalBossStruct::State, x
        beq @Done
        cmp #ALTERN8_BOSS_STATE_DEAD
        beq @Done
        cmp #ALTERN8_BOSS_STATE_DYING
        bne @CheckHurtTimer
        jmp @DoDying

@CheckHurtTimer:
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @CheckSpeedGate
        dec a
        sta a:ChemicalBossStruct::Hurt_Timer, x

@CheckSpeedGate:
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
        cmp #ALTERN8_BOSS_STATE_ENTERING
        beq @DoEntering

        lda #ALTERN8_BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        jmp @DoIdleCorner

@DoEntering:
        jsr StepAltern8LegAnim
        lda a:ChemicalBossStruct::Side, x
        bne @EnterRight

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        inc a
        sta a:ChemicalBossStruct::X_Pos, x
        bmi @EnteringDone
        lda #ALTERN8_BOSS_LEFT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #ALTERN8_BOSS_STATE_IDLE_CORNER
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
        cmp #ALTERN8_BOSS_RIGHT_POST_X
        beq @EnterRightArrived
        bcs @EnteringDone
@EnterRightArrived:
        lda #ALTERN8_BOSS_RIGHT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #ALTERN8_BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::Anim_Frame, x
        stz a:ChemicalBossStruct::Anim_Timer, x
        rts

@EnteringDone:
        sep #$20
        .a8
        rts

@DoIdleCorner:
        stz z:DP_TEMP_00

        lda a:ChemicalBossStruct::Side, x
        bne @RetreatXRight

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        cmp #ALTERN8_BOSS_LEFT_POST_X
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
        cmp #ALTERN8_BOSS_RIGHT_POST_X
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
        cmp #ALTERN8_BOSS_POST_Y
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
        jsr StepAltern8LegAnim
        rts

@StopLegsAtPost:
        stz a:ChemicalBossStruct::Anim_Frame, x
        stz a:ChemicalBossStruct::Anim_Timer, x
        rts

@DoDying:
        .a8
        lda a:ChemicalBossStruct::State_Timer, x
        inc a
        sta a:ChemicalBossStruct::State_Timer, x
        cmp #ALTERN8_BOSS_DYING_DURATION
        bcc @UpdateDyingStage

        lda #ALTERN8_BOSS_STATE_DEAD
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

.proc StepAltern8LegAnim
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
;   DrawAltern8Boss (100% sprites 16x16 + LUT O(1) - Entrada JSL/RTL limpa)
; =============================================================================
.proc DrawAltern8Boss
        .a8
        .i16
        phb
        lda #^DrawAltern8Boss
        pha
        plb

        lda Boss_Arena_Active
        beq @Exit
        lda Current_Stage
        cmp #STAGE_2
        bne @Exit

        stx Altern8_OAM_Ptr

        ldx #.loword(Altern8Boss1)
        jsr DrawSingleAltern8Boss
        ldx #.loword(Altern8Boss2)
        jsr DrawSingleAltern8Boss

        ldx Altern8_OAM_Ptr
@Exit:
        plb
        rtl
.endproc

.proc DrawSingleAltern8Boss
        .a8
        .i16
        stx Altern8_Curr_Ptr

        lda a:ChemicalBossStruct::State, x
        beq @SkipDraw
        cmp #ALTERN8_BOSS_STATE_DEAD
        beq @SkipDraw
        cmp #ALTERN8_BOSS_STATE_DYING
        bne @CheckHurtFlicker

        lda a:ChemicalBossStruct::State_Timer, x
        cmp #60
        bcc @DrawDyingLego
        and #%00000001
        beq @SkipDraw
@DrawDyingLego:
        jmp DrawAltern8DyingLego

@CheckHurtFlicker:
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @IsVisible
        and #%00000001
        beq @SkipDraw
        bra @IsVisible

@SkipDraw:
        rts

@IsVisible:
        lda #$31
        sta Altern8_Draw_Attr

        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        sta Altern8_Draw_X
        lda a:ChemicalBossStruct::Y_Pos, x
        sta Altern8_Draw_Y
        sep #$20
        .a8

        ; --- LINHA 0 (Y+0) ---
        lda #$00
        ldx #0
        ldy #0
        jsr EmitAltern8Part16x16

        lda #$02
        ldx #16
        ldy #0
        jsr EmitAltern8Part16x16

        lda #$04
        ldx #32
        ldy #0
        jsr EmitAltern8Part16x16

        lda #$06
        ldx #48
        ldy #0
        jsr EmitAltern8Part16x16

        ; --- LINHA 1 (Y+16) ---
        lda #$22
        ldx #16
        ldy #16
        jsr EmitAltern8Part16x16

        lda #$24
        ldx #32
        ldy #16
        jsr EmitAltern8Part16x16

        ; --- LINHA 2 (Y+32) ---
        lda #$40
        ldx #0
        ldy #32
        jsr EmitAltern8Part16x16

        lda #$42
        ldx #16
        ldy #32
        jsr EmitAltern8Part16x16

        lda #$44
        ldx #32
        ldy #32
        jsr EmitAltern8Part16x16

        lda #$46
        ldx #48
        ldy #32
        jsr EmitAltern8Part16x16

        ; --- LINHA 3 (Y+48) ---
        lda #$60
        ldx #0
        ldy #48
        jsr EmitAltern8Part16x16

        lda #$62
        ldx #16
        ldy #48
        jsr EmitAltern8Part16x16

        lda #$64
        ldx #32
        ldy #48
        jsr EmitAltern8Part16x16

        lda #$66
        ldx #48
        ldy #48
        jsr EmitAltern8Part16x16

        ; --- LINHA 4 (Y+64) ---
        lda #$80
        ldx #0
        ldy #64
        jsr EmitAltern8Part16x16

        lda #$82
        ldx #16
        ldy #64
        jsr EmitAltern8Part16x16

        lda #$84
LDX #32
ldy #64
jsr EmitAltern8Part16x16
lda #$86
ldx #48
ldy #64
jsr EmitAltern8Part16x16
; --- LINHA 5 (Y+80) ---
lda #$A0
ldx #0
ldy #80
jsr EmitAltern8Part16x16
lda #$A6
ldx #48
ldy #80
jsr EmitAltern8Part16x16
; --- PERNAS (16x16) ---
ldx Altern8_Curr_Ptr
lda a:ChemicalBossStruct::Anim_Frame, x
bne @LeftRaised
lda a:ChemicalBossStruct::State, x
cmp #ALTERN8_BOSS_STATE_IDLE_CORNER
bne @WalkFrame0
lda a:ChemicalBossStruct::Anim_Timer, x
beq @BothLegsGrounded
@WalkFrame0:
jsr DrawAltern8LeftLegGrounded
jsr DrawAltern8RightLegRaised
rts
@LeftRaised:
jsr DrawAltern8LeftLegRaised
jsr DrawAltern8RightLegGrounded
rts
@BothLegsGrounded:
jsr DrawAltern8LeftLegGrounded
jsr DrawAltern8RightLegGrounded
rts
.endproc
.proc EmitAltern8Part16x16
.a8
.i16
sta Altern8_Sprite_Tile
rep #$20
.a16
txa
clc
adc Altern8_Draw_X
sta z:DP_TEMP_00
tya
clc
adc Altern8_Draw_Y
sta z:DP_TEMP_02
sep #$20
.a8
jsr EmitAltern8OAMSprite16
rts
.endproc
.proc DrawAltern8DyingLego
.a8
.i16
lda #$31
sta Altern8_Draw_Attr
rep #$20
.a16
lda a:ChemicalBossStruct::X_Pos, x
sta Altern8_Draw_X
lda a:ChemicalBossStruct::Y_Pos, x
sta Altern8_Draw_Y
sep #$20
.a8
lda a:ChemicalBossStruct::Anim_Frame, x
asl a
tay
rep #$20
.a16
lda a:Altern8_Lego_Table, y
sta z:DP_TEMP_06_WORD
sep #$20
.a8
ldy #0
@LegoLoop:
lda (DP_TEMP_06_WORD), y
cmp #$FF
beq @LegoDone
sta Altern8_Sprite_Tile
iny
lda (DP_TEMP_06_WORD), y
sta z:DP_TEMP_00
iny
lda (DP_TEMP_06_WORD), y
sta z:DP_TEMP_02
iny
lda (DP_TEMP_06_WORD), y
sta Altern8_Draw_Attr
iny
phy
rep #$20
.a16
lda z:DP_TEMP_00
and #$00FF
cmp #$0080
bcc @PosX
ora #$FF00
@PosX:
clc
adc Altern8_Draw_X
sta z:DP_TEMP_00
lda z:DP_TEMP_02
and #$00FF
cmp #$0080
bcc @PosY
ora #$FF00
@PosY:
clc
adc Altern8_Draw_Y
sta z:DP_TEMP_02
sep #$20
.a8
jsr EmitAltern8OAMSprite16
ply
bra @LegoLoop
@LegoDone:
rts
.endproc
.proc DrawAltern8LeftLegGrounded
.a8
.i16
lda #$A2
ldx #16
ldy #80
jsr EmitAltern8Part16x16
lda #$C2
ldx #16
ldy #96
jsr EmitAltern8Part16x16
lda #$E2
ldx #16
ldy #112
jsr EmitAltern8Part16x16
rts
.endproc
.proc DrawAltern8LeftLegRaised
.a8
.i16
lda #$88
ldx #16
ldy #80
jsr EmitAltern8Part16x16
lda #$A8
ldx #16
ldy #96
jsr EmitAltern8Part16x16
lda #$C8
ldx #16
ldy #112
jsr EmitAltern8Part16x16
rts
.endproc
.proc DrawAltern8RightLegGrounded
.a8
.i16
lda #$A4
ldx #32
ldy #80
jsr EmitAltern8Part16x16
lda #$C4
ldx #32
ldy #96
jsr EmitAltern8Part16x16
lda #$E4
ldx #32
ldy #112
jsr EmitAltern8Part16x16
rts
.endproc
.proc DrawAltern8RightLegRaised
.a8
.i16
lda Altern8_Draw_Attr
pha
eor #$40
sta Altern8_Draw_Attr
lda #$88
ldx #32
ldy #80
jsr EmitAltern8Part16x16
lda #$A8
ldx #32
ldy #96
jsr EmitAltern8Part16x16
lda #$C8
ldx #32
ldy #112
jsr EmitAltern8Part16x16
pla
sta Altern8_Draw_Attr
rts
.endproc
.proc EmitAltern8OAMSprite16
.a8
.i16
rep #$20
.a16
lda Altern8_OAM_Ptr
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
ldx Altern8_OAM_Ptr
sep #$20
.a8
lda z:DP_TEMP_00
sta OAMMIRROR, x
lda z:DP_TEMP_02
sta OAMMIRROR + 1, x
lda Altern8_Sprite_Tile
sta OAMMIRROR + 2, x
lda Altern8_Draw_Attr
sta OAMMIRROR + 3, x
lda #0
ldy z:DP_TEMP_00
bpl @NoXSign
lda #$01
@NoXSign:
sta Altern8_High_Bits
rep #$20
.a16
lda Altern8_OAM_Ptr
lsr a
lsr a
tay
inc a
asl a
asl a
sta Altern8_OAM_Ptr
sep #$20
.a8
lda a:Altern8_OAM_Hi_Shift, y
ora Altern8_High_Bits
tax
lda a:Altern8_OAM_Hi_Lut, x
sta Altern8_High_Bits
lda a:Altern8_OAM_Hi_Byte, y
rep #$20
.a16
and #$00FF
clc
adc #$0200
tax
sep #$20
.a8
lda OAMMIRROR, x
and a:Altern8_OAM_Hi_Clear, y
ora Altern8_High_Bits
sta OAMMIRROR, x
rts
@SkipSprite:
sep #$20
.a8
rts
.endproc