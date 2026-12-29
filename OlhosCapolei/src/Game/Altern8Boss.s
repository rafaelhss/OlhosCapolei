; -----------------------------------------------------------------------------
;   File: Altern8Boss.s (8 Caixas Independentes 48x64 - Gravidade + Sprites 16x16)
; -----------------------------------------------------------------------------

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "PPU.inc"
.include "BigHero.inc"
.include "BossArena.inc"
.include "Weapon2.inc"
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
            .byte 0, 4, 8, 12
        .endrep

Altern8_OAM_Hi_Clear:
        .repeat 32
            .byte %11111100, %11110011, %11001111, %00111111
        .endrep

; LUT para sprites 16x16 (Caixas vivas e Explosao LEGO)
Altern8_OAM_Hi_Lut_16:
        .byte $00, $01, $00, $00
        .byte $00, $04, $00, $00
        .byte $00, $10, $00, $00
        .byte $00, $40, $00, $00

; Ponteiros para os 8 inimigos independentes (0..3 Esquerda, 4..7 Direita)
Altern8_Boss_Ptrs:
        .addr Altern8Boss1, Altern8Boss2, Altern8Boss3, Altern8Boss4
        .addr Altern8Boss5, Altern8Boss6, Altern8Boss7, Altern8Boss8

; Posicao Y inicial de cada caixa da pilha
Altern8_Stack_Y_Table:
        .word ALTERN8_BOSS_POST_Y + (0 * ALTERN8_BOSS_STACK_STEP_Y)
        .word ALTERN8_BOSS_POST_Y + (1 * ALTERN8_BOSS_STACK_STEP_Y)
        .word ALTERN8_BOSS_POST_Y + (2 * ALTERN8_BOSS_STACK_STEP_Y)
        .word ALTERN8_BOSS_POST_Y + (3 * ALTERN8_BOSS_STACK_STEP_Y)

; Matriz 48x64 (3 colunas x 4 linhas = 12 sprites 16x16)
; Formato: Tile, Offset_X, Offset_Y
Altern8_Box_Parts:
        ; Linha 0 (Y = 0)
        .byte $00,  0,  0
        .byte $02, 16,  0
        .byte $04, 32,  0
        ; Linha 1 (Y = 16)
        .byte $20,  0, 16
        .byte $22, 16, 16
        .byte $24, 32, 16
        ; Linha 2 (Y = 32)
        .byte $40,  0, 32
        .byte $42, 16, 32
        .byte $44, 32, 32
        ; Linha 3 (Y = 48)
        .byte $60,  0, 48
        .byte $62, 16, 48
        .byte $64, 32, 48
        .byte $FF


; Matriz 48x64 Espelhada (H-Flip para o lado direito: colunas 32, 16, 0)
Altern8_Box_Parts_Right:
        ; Linha 0 (Y = 0)
        .byte $00, 32,  0
        .byte $02, 16,  0
        .byte $04,  0,  0
        ; Linha 1 (Y = 16)
        .byte $20, 32, 16
        .byte $22, 16, 16
        .byte $24,  0, 16
        ; Linha 2 (Y = 32)
        .byte $40, 32, 32
        .byte $42, 16, 32
        .byte $44,  0, 32
        ; Linha 3 (Y = 48)
        .byte $60, 32, 48
        .byte $62, 16, 48
        .byte $64,  0, 48
        .byte $FF

; Explosao LEGO adaptada para a grade 48x64 (tiles $00..$64)
Altern8_Lego_Table:
        .addr Altern8_Lego_Frame0
        .addr Altern8_Lego_Frame1
        .addr Altern8_Lego_Frame2
        .addr Altern8_Lego_Frame3

Altern8_Lego_Frame0:
        .byte $00, <-10,  <-6, $31
        .byte $04,   42,  <-6, $31
        .byte $20,    4,   10, $71
        .byte $24,   28,   10, $71
        .byte $40,  <-8,   34, $B1
        .byte $44,   40,   34, $B1
        .byte $60,    8,   48, $31
        .byte $64,   24,   48, $31
        .byte $FF

Altern8_Lego_Frame1:
        .byte $00, <-18,   28, $B1
        .byte $04,   50,   28, $B1
        .byte $20,  <-2,   36, $31
        .byte $24,   34,   36, $31
        .byte $40, <-14,   48, $71
        .byte $44,   46,   48, $71
        .byte $60,    6,   52, $31
        .byte $64,   26,   52, $31
        .byte $FF

Altern8_Lego_Frame2:
        .byte $00, <-22,   22, $71
        .byte $04,   54,   22, $71
        .byte $20,  <-4,   30, $B1
        .byte $24,   36,   30, $B1
        .byte $40, <-18,   42, $31
        .byte $44,   50,   42, $31
        .byte $60,    8,   46, $B1
        .byte $64,   24,   46, $B1
        .byte $FF

Altern8_Lego_Frame3:
        .byte $00, <-24,   48, $B1
        .byte $04,   56,   48, $B1
        .byte $20,  <-6,   48, $31
        .byte $24,   38,   48, $31
        .byte $40, <-20,   50, $71
        .byte $44,   52,   50, $71
        .byte $60,    8,   50, $31
        .byte $64,   24,   50, $31
        .byte $FF

; =============================================================================
;   VARIAVEIS EM WRAM (BSS) - 8 Caixas Independentes (8 * 32 = 256 bytes)
; =============================================================================
.segment "BSS"
Altern8Boss1:        .tag ChemicalBossStruct
Altern8Boss2:        .tag ChemicalBossStruct
Altern8Boss3:        .tag ChemicalBossStruct
Altern8Boss4:        .tag ChemicalBossStruct
Altern8Boss5:        .tag ChemicalBossStruct
Altern8Boss6:        .tag ChemicalBossStruct
Altern8Boss7:        .tag ChemicalBossStruct
Altern8Boss8:        .tag ChemicalBossStruct

Altern8_OAM_Ptr:     .res 2
Altern8_Curr_Ptr:    .res 2
Altern8_Draw_X:      .res 2
Altern8_Draw_Y:      .res 2
Altern8_Draw_Attr:   .res 1
Altern8_Sprite_Tile: .res 1
Altern8_High_Bits:   .res 1
Altern8_Box_VelY:    .res 8
Altern8_Stack_Floor: .res 2

; =============================================================================
;   CODIGO EM ROM4 (BOSS2_CODE - Banco $04)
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
        cpx #(ALTERN8_BOSS_COUNT * 32)
        bcc @ClearLoop

        ldx #0
@ClearVelLoop:
        stz Altern8_Box_VelY, x
        inx
        cpx #8
        bcc @ClearVelLoop

        ldy #0
@InitLoop:
        cpy #(ALTERN8_BOSS_COUNT * 2)
        bcs @InitDone

        rep #$20
        .a16
        lda a:Altern8_Boss_Ptrs, y
        tax
        sep #$20
        .a8

        lda #ALTERN8_BOSS_STATE_ENTERING
        sta a:ChemicalBossStruct::State, x
        lda #ALTERN8_BOSS_MAX_HP
        sta a:ChemicalBossStruct::HP, x

        rep #$20
        .a16
        tya
        and #$0006
        sta z:DP_TEMP_00
        phx
        ldx z:DP_TEMP_00
        lda a:Altern8_Stack_Y_Table, x
        plx
        sta a:ChemicalBossStruct::Y_Pos, x

        cpy #8
        bcs @InitRightSide

        lda #ALTERN8_BOSS_LEFT_START_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #0
        sta a:ChemicalBossStruct::Side, x
        bra @NextInit

@InitRightSide:
        .a16
        lda #ALTERN8_BOSS_RIGHT_START_X
        sta a:ChemicalBossStruct::X_Pos, x
        sep #$20
        .a8
        lda #1
        sta a:ChemicalBossStruct::Side, x

@NextInit:
        iny
        iny
        bra @InitLoop

@InitDone:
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

        stz z:DP_TEMP_08                ; Contador de caixas ainda vivas

        ; Atualiza Pilha Esquerda (indices 3 -> 2 -> 1 -> 0, de baixo para cima)
        ldy #6                          ; Indice 3 * 2 = 6
        jsr UpdateBoxStackGravity

        ; Atualiza Pilha Direita (indices 7 -> 6 -> 5 -> 4, de baixo para cima)
        ldy #14                         ; Indice 7 * 2 = 14
        jsr UpdateBoxStackGravity

        lda z:DP_TEMP_08
        bne @Done
        jsl StartBossVictory

@Done:
        plb
        rtl
.endproc

; =============================================================================
;   Atualiza 1 pilha de 4 caixas de baixo para cima (Y = indice inicial * 2)
; =============================================================================
.proc UpdateBoxStackGravity
        .a8
        .i16
        ; Piso inicial da pilha = Y da caixa da base (POST_Y + 3 * STEP_Y)
        rep #$20
        .a16
        lda #(ALTERN8_BOSS_POST_Y + (3 * ALTERN8_BOSS_STACK_STEP_Y))
        sta Altern8_Stack_Floor
        sep #$20
        .a8

        ldx #4                          ; 4 caixas por pilha
@StackLoop:
        phx
        phy

        rep #$20
        .a16
        lda a:Altern8_Boss_Ptrs, y
        tax                             ; X = ponteiro da caixa atual
        sep #$20
        .a8

        ; Converte offset Y (0,2,4..14) para indice (0..7) em DP_TEMP_02
        tya
        lsr a
        sta z:DP_TEMP_02

        jsr UpdateSingleAltern8Boss

        ; Se a caixa esta viva (nao DYING nem DEAD), ela sustenta a caixa de cima
        lda a:ChemicalBossStruct::State, x
        cmp #ALTERN8_BOSS_STATE_DEAD
        beq @NextInStack
        inc z:DP_TEMP_08                ; Conta como viva para condicao de vitoria

        cmp #ALTERN8_BOSS_STATE_DYING
        beq @NextInStack                ; Caixa explodindo ja libera o espaco para a de cima cair

        ; Atualiza o piso para a proxima caixa acima: Stack_Floor = (Caixa Y) - STEP_Y
        rep #$20
        .a16
        lda a:ChemicalBossStruct::Y_Pos, x
        sec
        sbc #ALTERN8_BOSS_STACK_STEP_Y
        sta Altern8_Stack_Floor
        sep #$20
        .a8

@NextInStack:
        ply
        plx
        dey
        dey
        dex
        bne @StackLoop
        rts
.endproc

; =============================================================================
;   Atualiza 1 caixa independente (Entrada horizontal + Gravidade vertical)
; =============================================================================
.proc UpdateSingleAltern8Boss
        .a8
        .i16
        lda a:ChemicalBossStruct::State, x
        beq @Done
        cmp #ALTERN8_BOSS_STATE_DEAD
        beq @Done
        cmp #ALTERN8_BOSS_STATE_DYING
        bne @Continue
        jmp @DoDying

@Continue:
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @CheckHorizontal
        dec a
        sta a:ChemicalBossStruct::Hurt_Timer, x

@CheckHorizontal:
        lda a:ChemicalBossStruct::State, x
        cmp #ALTERN8_BOSS_STATE_ENTERING
        bne @ApplyGravity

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
        bra @ApplyGravity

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
        bra @ApplyGravity

@EnteringDone:
        sep #$20
        .a8

        ; ---------------------------------------------------------------------
        ; FISICA DE GRAVIDADE (Cai ate Altern8_Stack_Floor com pequeno bounce)
        ; ---------------------------------------------------------------------
@ApplyGravity:
        rep #$20
        .a16
        lda z:DP_TEMP_02
        and #$00FF
        tay                             ; Y = indice exato 0..7 (byte alto zerado)

        lda a:ChemicalBossStruct::Y_Pos, x
        cmp Altern8_Stack_Floor
        bcc @IsAboveFloor
        bne @SnapToFloor

        ; Ja esta no piso: zera velocidade residual
        sep #$20
        .a8
        lda a:Altern8_Box_VelY, y
        beq @Done
        lda #00
        sta a:Altern8_Box_VelY, y
@Done:
        rts

@IsAboveFloor:
        sep #$20
        .a8
        ; Acelera gravidade (VelY += 1, maximo +6 px/frame)
        lda a:Altern8_Box_VelY, y
        bmi @IncVel
        cmp #6
        bcs @MoveVertical
@IncVel:
        inc a
        sta a:Altern8_Box_VelY, y

@MoveVertical:
        ; Soma VelY (8-bit com sinal) em Y_Pos (16-bit)
        lda a:Altern8_Box_VelY, y
        rep #$20
        .a16
        and #$00FF
        cmp #$0080
        bcc @PosVel
        ora #$FF00
@PosVel:
        clc
        adc a:ChemicalBossStruct::Y_Pos, x
        sta a:ChemicalBossStruct::Y_Pos, x

        ; Checa se atingiu ou ultrapassou Altern8_Stack_Floor
        cmp Altern8_Stack_Floor
        bcc @Done16

@SnapToFloor:
        .a16
        lda Altern8_Stack_Floor
        sta a:ChemicalBossStruct::Y_Pos, x
        sep #$20
        .a8

        ; Pequeno quique se vinha caindo rapido
        lda a:Altern8_Box_VelY, y
        cmp #1
        bcc @StopBounce
        lda #$FC                        ; -4 px/frame
        sta a:Altern8_Box_VelY, y
        rts

@StopBounce:
        lda #00
        sta a:Altern8_Box_VelY, y
        rts

@Done16:
        sep #$20
        .a8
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

; =============================================================================
;   Colisao de Chain e Wood (Equipadas) contra todas as 8 caixas independentes
; =============================================================================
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
        lda a:WeaponStruct::Weapon_ID, x
        cmp #WEAPON_ID_CHAIN
        beq @CheckEquippedMelee
        cmp #WEAPON_ID_WOOD
        bne @NextWeapon

@CheckEquippedMelee:
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_EQUIPPED
        bne @NextWeapon

        lda a:WeaponStruct::Hitbox_Active, x
        beq @NextWeapon

        phy
        ldy #0
@BoxHitLoop:
        cpy #(ALTERN8_BOSS_COUNT * 2)
        bcs @DoneBoxLoop

        rep #$20
        .a16
        lda a:Altern8_Boss_Ptrs, y
        tax
        sep #$20
        .a8

        phy
        jsr CheckSingleAltern8MeleeHit
        ply

        iny
        iny
        bra @BoxHitLoop

@DoneBoxLoop:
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
        ; Caixa X1 (X+4) < Weapon Hitbox_X2
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #4
        cmp a:WeaponStruct::Hitbox_X2, y
        bcs @NoHit16

        ; Caixa X2 (X+44, pois largura = 48px) > Weapon Hitbox_X1
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #(ALTERN8_BOSS_WIDTH - 4)
        cmp a:WeaponStruct::Hitbox_X1, y
        bcc @NoHit16
        beq @NoHit16

        ; Caixa Y1 (Y+4) < Weapon Hitbox_Y2
        lda a:WeaponStruct::Hitbox_Y2, y
        and #$00FF
        sta z:DP_TEMP_00
        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #4
        cmp z:DP_TEMP_00
        bcs @NoHit16

        ; Caixa Y2 (Y+60, pois altura = 64px) > Weapon Hitbox_Y1
        lda a:WeaponStruct::Hitbox_Y1, y
        and #$00FF
        sta z:DP_TEMP_00
        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #(ALTERN8_BOSS_HEIGHT - 4)
        cmp z:DP_TEMP_00
        bcc @NoHit16
        beq @NoHit16

        ; --- ACERTOU A CAIXA COM CHAIN OU WOOD! ---
        inc Stage_Attacks_Landed
        sep #$20
        .a8
        ldx z:DP_TEMP_08

        lda #ALTERN8_BOSS_HURT_DURATION
        sta a:ChemicalBossStruct::Hurt_Timer, x

        lda a:ChemicalBossStruct::HP, x
        sec
        sbc #1
        bcs @StoreHP
        lda #0
@StoreHP:
        sta a:ChemicalBossStruct::HP, x
        bne @DoneHit

        lda #ALTERN8_BOSS_STATE_DYING
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::State_Timer, x
@DoneHit:
        rts

@NoHit16:
        sep #$20
        .a8
        rts
.endproc

; =============================================================================
;   DrawAltern8Boss (8 Caixas Independentes 48x64: 12 sprites 16x16 por caixa)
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

        ldy #0
@DrawLoop:
        cpy #(ALTERN8_BOSS_COUNT * 2)
        bcs @DoneDraw

        rep #$20
        .a16
        lda a:Altern8_Boss_Ptrs, y
        tax
        sep #$20
        .a8

        phy
        jsr DrawSingleAltern8Box
        ply

        iny
        iny
        bra @DrawLoop

@DoneDraw:
        ldx Altern8_OAM_Ptr
@Exit:
        plb
        rtl
.endproc

.proc DrawSingleAltern8Box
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
        ; Verifica se ainda cabem 12 sprites (48 bytes) na OAM
        rep #$20
        .a16
        lda Altern8_OAM_Ptr
        cmp #($0200 - 48)
        bcc @HasRoom
        sep #$20
        .a8
        rts

@HasRoom:
        .a16
        lda a:ChemicalBossStruct::X_Pos, x
        sta Altern8_Draw_X
        lda a:ChemicalBossStruct::Y_Pos, x
        sta Altern8_Draw_Y

        lda #.loword(Altern8_Box_Parts)
        sta z:DP_TEMP_06_WORD
        lda #$3100                      ; Byte alto = Attr ($31), Byte baixo = 0
        sta z:DP_TEMP_04

        sep #$20
        .a8
        lda a:ChemicalBossStruct::Side, x
        beq @StartFastLoop

        rep #$20
        .a16
        lda #.loword(Altern8_Box_Parts_Right)
        sta z:DP_TEMP_06_WORD
        lda #$7100                      ; Byte alto = Attr ($71 = H-Flip), Byte baixo = 0
        sta z:DP_TEMP_04


@StartFastLoop:
        rep #$20
        .a16
        ldy #0
        ldx Altern8_OAM_Ptr

@FastPartsLoop:
        ; Byte 0 = Tile, Byte 1 = Offset_X
        lda (DP_TEMP_06_WORD), y
        and #$00FF
        ora z:DP_TEMP_04
        sta OAMMIRROR + 2, x

        ; Calcula X_Pos + Offset_X
        lda (DP_TEMP_06_WORD), y
        xba
        and #$00FF
        clc
        adc Altern8_Draw_X
        sta z:DP_TEMP_00                ; Salva X completo (16-bit) para checar bit 8

        ; Calcula Y_Pos + Offset_Y (Byte 2 da tabela)
        iny
        iny
        lda (DP_TEMP_06_WORD), y
        and #$00FF
        clc
        adc Altern8_Draw_Y
        xba                             ; Move Y para o byte alto
        and #$FF00
        sta z:DP_TEMP_02
        lda z:DP_TEMP_00
        and #$00FF
        ora z:DP_TEMP_02                ; Combina X (low) e Y (high) em 1 escrita!
        sta OAMMIRROR, x

        ; Atualiza OAM High Table (bit X8 + bit Size=16x16)
        phx
        txa
        lsr a
        lsr a
        tay                             ; Y = indice do sprite (0..127)
        lda z:DP_TEMP_00
        and #$0100                      ; Checa bit 8 do X (negativo ou >= 256)
        beq @NoX8
        lda #1
@NoX8:
        ora a:Altern8_OAM_Hi_Shift, y
        tax
        sep #$20
        .a8
        lda a:Altern8_OAM_Hi_Lut_16, x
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

        rep #$20
        .a16
        plx
        inx
        inx
        inx
        inx

        ; Recalcula Y da tabela: ((X - Altern8_OAM_Ptr) / 4) * 3
        txa
        sec
        sbc Altern8_OAM_Ptr
        lsr a
        lsr a
        sta z:DP_TEMP_00
        asl a
        clc
        adc z:DP_TEMP_00                ; Y = sprite_idx * 3
        tay
        cpy #36                         ; 12 sprites * 3 bytes = 36 (condicao exata de parada)
        bcs @EndFastLoop
        jmp @FastPartsLoop

@EndFastLoop:
        stx Altern8_OAM_Ptr
        sep #$20
        .a8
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

; =============================================================================
;   Emite Sprite 16x16 na OAMMIRROR (Caixas vivas e Estilhacos LEGO)
; =============================================================================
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
        lda a:Altern8_OAM_Hi_Lut_16, x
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
