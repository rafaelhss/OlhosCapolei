; -----------------------------------------------------------------------------
;   File: ChemicalBoss.s (Etapa 1: Spawn nas laterais + Caminhada 100% 16x16)
; -----------------------------------------------------------------------------

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "PPU.inc"
.include "BossArena.inc"
.include "ChemicalBoss.inc"

.import Boss_Arena_Active

.segment "RODATA"
; Tabelas O(1) para calcular byte e bit-shift da tabela alta da OAM ($0200..$021F)
Boss_OAM_Hi_Byte:
        .repeat 32, I
            .byte I, I, I, I
        .endrep

Boss_OAM_Hi_Shift:
        .repeat 32
            .byte 0, 2, 4, 6
        .endrep

; Máscara AND para limpar os 2 bits antigos do slot antes de gravar
Boss_OAM_Hi_Clear:
        .repeat 32
            .byte %11111100, %11110011, %11001111, %00111111
        .endrep

; Valores pré-shiftados para [Size=0, X9=0] e [Size=0, X9=1]
Boss_OAM_Hi_Lut:
        .byte $00, $01, $00, $00        ; Shift 0
        .byte $00, $04, $00, $00        ; Shift 2
        .byte $00, $10, $00, $00        ; Shift 4
        .byte $00, $40, $00, $00        ; Shift 6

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

; -----------------------------------------------------------------------------
;   InitChemicalBosses: Spawna os 2 robôs fora das bordas da tela
; -----------------------------------------------------------------------------
.proc InitChemicalBosses
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@ClearLoop:
        stz ChemicalBoss1, x
        inx
        cpx #64
        bcc @ClearLoop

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

; -----------------------------------------------------------------------------
;   UpdateChemicalBosses
; -----------------------------------------------------------------------------
.proc UpdateChemicalBosses
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Boss_Arena_Active
        beq @Exit

        ldx #.loword(ChemicalBoss1)
        jsr UpdateSingleChemicalBoss

        ldx #.loword(ChemicalBoss2)
        jsr UpdateSingleChemicalBoss

@Exit:
        plp
        rts
.endproc

.proc UpdateSingleChemicalBoss
        .a8
        .i16
        lda a:ChemicalBossStruct::State, x
        cmp #BOSS_STATE_ENTERING
        bne @Done

        ; Alterna perna a cada 10 frames durante a caminhada
        inc a:ChemicalBossStruct::Anim_Timer, x
        lda a:ChemicalBossStruct::Anim_Timer, x
        cmp #10
        bcc @MoveBoss
        stz a:ChemicalBossStruct::Anim_Timer, x
        lda a:ChemicalBossStruct::Anim_Frame, x
        eor #$01
        sta a:ChemicalBossStruct::Anim_Frame, x

@MoveBoss:
        lda a:ChemicalBossStruct::Side, x
        bne @MoveRightBoss

        ; Robô Esquerdo: caminha +1px/frame de -64 até 0
        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        inc a
        sta a:ChemicalBossStruct::X_Pos, x
        bmi @StillMoving
        lda #BOSS_LEFT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::Anim_Frame, x
        rts

@MoveRightBoss:
        ; Robô Direito: caminha -1px/frame de 256 até 192
        rep #$20
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        dec a
        sta a:ChemicalBossStruct::X_Pos, x
        cmp #BOSS_RIGHT_POST_X
        beq @ReachedRightPost
        bcs @StillMoving

@ReachedRightPost:
        lda #BOSS_RIGHT_POST_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #BOSS_STATE_IDLE_CORNER
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::Anim_Frame, x
        rts

@StillMoving:
        sep #$20
        .a8
@Done:
        rts
.endproc
; =============================================================================
;   DrawChemicalBosses (100% sprites 16x16 + LUT O(1) — zero risco na OAM)
; =============================================================================
.proc DrawChemicalBosses
        .a8
        .i16
        lda Boss_Arena_Active
        beq @Exit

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

        lda a:ChemicalBossStruct::State, x
        bne @IsVisible
        rts

@IsVisible:
        lda #$21                        ; Prioridade 2 ($20) + Página 1 VRAM $1000 ($01)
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
        lda a:ChemicalBossStruct::State, x
        cmp #BOSS_STATE_IDLE_CORNER
        beq @BothLegsGrounded

        lda a:ChemicalBossStruct::Anim_Frame, x
        bne @LeftRaised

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

; -----------------------------------------------------------------------------
;   Helper: EmitBossPart16x16 (A = Tile, X = Offset X, Y = Offset Y)
; -----------------------------------------------------------------------------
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

; -----------------------------------------------------------------------------
;   Sub-rotinas de Pernas (16x16)
; -----------------------------------------------------------------------------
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
        ldy #72
        jsr EmitBossPart16x16

        lda #$A8
        ldx #16
        ldy #88
        jsr EmitBossPart16x16

        lda #$C8
        ldx #16
        ldy #104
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
        ora #$40
        sta Boss_Draw_Attr

        lda #$88
        ldx #32
        ldy #72
        jsr EmitBossPart16x16

        lda #$A8
        ldx #32
        ldy #88
        jsr EmitBossPart16x16

        lda #$C8
        ldx #32
        ldy #104
        jsr EmitBossPart16x16

        pla
        sta Boss_Draw_Attr
        rts
.endproc

; -----------------------------------------------------------------------------
;   EmitBossOAMSprite16: Sempre 16x16 (Size = 0) com LUT em O(1)
; -----------------------------------------------------------------------------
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

        ; Size é sempre 0 (16x16); checa apenas bit 9 do X negativo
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
