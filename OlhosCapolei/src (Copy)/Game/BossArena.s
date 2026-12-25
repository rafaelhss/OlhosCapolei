; -----------------------------------------------------------------------------
;   File: BossArena.s
;   Description: Transição, carga e animação das arenas de chefe
; -----------------------------------------------------------------------------

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "PPU.inc"
.include "Assets.inc"
.include "BigHero.inc"
.include "BossArena.inc"

.import Game_State
.import Camera_X
.import Camera_Lock_X
.import Go_Sign_Timer
.import Go_Sign_Dirty
.import Stage_Max_Camera_X
.import Stage_Script_Ptr
.import HUD_Dirty_Flag
.import BigHero

.import InitAllMeleeCrabs
.import InitAllWeapons
.import ResetEnemyBullets
.import ResetSpecialItems
.import Stage1_Boss_Script
.import HideUnusedOAMSlots

.import DrawBG32x32Block
.import ClearBGRowSpan

.import BoateData
.import BoatePal

.segment "RODATA"

CLUB_EMPTY_TILE = $FF
CLUB_PAL_NORM   = $10                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, Normal
CLUB_PAL_HFLIP  = $50                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, H-Flip
CLUB_PAL_PRIO   = $30                   ; Paleta BG 4 (CGRAM $40), Prioridade 1, Normal
CLUB_PAL_PRIO_H = $70                   ; Paleta BG 4 (CGRAM $40), Prioridade 1, H-Flip

; Tabela HDMA Canal 6: Degradê do teto em COLDATA ($2132)
Club_Sky_HDMA_Table:
        .byte 16, $E9   ; Linhas   0.. 15: COLDATA Cinza R=G=B=9
        .byte 16, $E8   ; Linhas  16.. 31: COLDATA Cinza R=G=B=8
        .byte 16, $E7   ; Linhas  32.. 47: COLDATA Cinza R=G=B=7
        .byte 16, $E6   ; Linhas  48.. 63: COLDATA Cinza R=G=B=6
        .byte 16, $E5   ; Linhas  64.. 79: COLDATA Cinza R=G=B=5
        .byte 16, $E4   ; Linhas  80.. 95: COLDATA Cinza R=G=B=4
        .byte 16, $E3   ; Linhas  96..111: COLDATA Cinza R=G=B=3
        .byte 16, $E2   ; Linhas 112..127: COLDATA Cinza R=G=B=2
        .byte 16, $E1   ; Linhas 128..143: COLDATA Cinza R=G=B=1
        .byte 16, $E0   ; Linhas 144..159: COLDATA Cinza R=G=B=0
        .byte 64, $E0   ; Linhas 160..223: COLDATA Preto puro (R=G=B=0)
        .byte $00       ; Fim da tabela HDMA

.segment "CODE"

; -----------------------------------------------------------------------------
;   SetupClubSkyHDMA: Configura HDMA do Degradê do teto (Cinza escuro -> Preto)
; -----------------------------------------------------------------------------
.proc SetupClubSkyHDMA
        .a8
        .i16
        lda #$02                        ; Habilita Color Math com Sub Screen / Fixed Color
        sta CGSWSEL
        lda #$20                        ; Soma COLDATA ($2132) apenas no Backdrop (fundo)
        sta CGADSUB

        lda #$00                        ; Transfer Mode 0: 1 byte -> $2132
        sta DMAP6
        lda #$32                        ; PPU Register $2132 (COLDATA)
        sta BBAD6
        ldx #.loword(Club_Sky_HDMA_Table)
        stx A1T6L
        lda #^Club_Sky_HDMA_Table
        sta A1T6B

        lda #$40                        ; Ativa Canal 6 de HDMA (bit 6)
        sta HDMAEN
        rts
.endproc

; -----------------------------------------------------------------------------
;   StartBossArenaTransition
; -----------------------------------------------------------------------------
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

; -----------------------------------------------------------------------------
;   UpdateBossTransition
; -----------------------------------------------------------------------------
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

        ; Liga a animação da Boate
        lda #1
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

        ; Carrega cenário da Boate (Fundo Preto + Degradê Cinza no Teto)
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

; -----------------------------------------------------------------------------
;   LoadBoss1ClubArena
; -----------------------------------------------------------------------------
.proc LoadBoss1ClubArena
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; 1. Pinta Cor $00 (Backdrop) com Preto Puro ($0000)
        stz CGADD
        stz CGDATA
        stz CGDATA

        ; 2. Carrega a Paleta da Boate (32 bytes = 16 cores) na Paleta BG 4 (índice $40)
        lda #$40
        sta CGADD
        ldx #0
@LoadBoatePal:
        lda f:BoatePal, x
        sta CGDATA
        inx
        cpx #32
        bcc @LoadBoatePal

        ; 3. Envia BoateData (8192 bytes = 256 tiles) para VRAM $2000 (BG1 e BG2)
        lda #$80
        sta VMAINC
        ldx #$2000
        stx VMADDL
        ldx #0
@LoadBoateTiles:
        lda f:BoateData, x
        sta VMDATAL
        inx
        lda f:BoateData, x
        sta VMDATAH
        inx
        cpx #8192
        bcc @LoadBoateTiles

        ; 4. Limpa BG1 ($4000) e BG2 ($4800) com Tile $FF (Transparente)
        ldx #$4000
        stx VMADDL
        ldx #0
@ClearBG1Club:
        lda #CLUB_EMPTY_TILE
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #2048
        bcc @ClearBG1Club

        ldx #$4800
        stx VMADDL
        ldx #0
@ClearBG2Club:
        lda #CLUB_EMPTY_TILE
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #2048
        bcc @ClearBG2Club

        ; =====================================================================
        ;   5. MONTA CENÁRIO NO BG2 (VRAM $4800 - CAMADA DE TRÁS, PRIO 0)
        ; =====================================================================

        ; --- A. Pista Quadriculada (Rows 20..28 para cobrir os 4px de BG2VOFS) ---
        ldx #($4800 + (20 * 32))
        stx VMADDL
        ldy #0
@FloorRow:
        ldx #0
@FloorCol:
        txa
        lsr
        sta z:DP_TEMP_00
        tya
        lsr
        eor z:DP_TEMP_00
        and #$01
        beq @IsBlackSquare
        lda #$24
        bra @AddSubTileOffset
@IsBlackSquare:
        lda #$04
@AddSubTileOffset:
        sta z:DP_TEMP_01
        txa
        and #$01
        clc
        adc z:DP_TEMP_01
        sta z:DP_TEMP_01
        tya
        and #$01
        beq @WriteFloorTile
        lda z:DP_TEMP_01
        clc
        adc #$10
        sta z:DP_TEMP_01
@WriteFloorTile:
        lda z:DP_TEMP_01
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        inx
        cpx #32
        bcc @FloorCol
        iny
        cpy #9
        bcc @FloorRow

        ; --- B. Corpos dos 4 Crabs da Fila de Trás no BG2 ($4800, Prio 0) ---
        ldx #($4800 + (13 * 32) + 0)
        jsr DrawClubVaderBody
        ldx #($4800 + (13 * 32) + 24)
        jsr DrawClubVaderBody

        ldx #($4800 + (12 * 32) + 6)
        jsr DrawClubVaderBody
        ldx #($4800 + (12 * 32) + 18)
        jsr DrawClubVaderBody

        ; =====================================================================
        ;   6. MONTA CENÁRIO NO BG1 (VRAM $4000)
        ; =====================================================================

        ; --- A. Corpos dos 2 Crabs Inner da Fila de Baixo no BG1 ($4000, Prio 0) ---
        ldx #($4000 + (16 * 32) + 4)
        jsr DrawClubVaderBody
        ldx #($4000 + (16 * 32) + 20)
        jsr DrawClubVaderBody

        ; --- B. Corpos dos 2 Crabs Outer da Fila de Baixo ---
        jsr DrawClubVaderBodyLeftEdge
        jsr DrawClubVaderBodyRightEdge

        ; --- C. Corpos e Cabeças dos 2 DJs no BG1 com PRIORIDADE 1 ($30) ---
        lda #CLUB_PAL_PRIO
        sta z:DP_TEMP_04

        lda #$80
        ldx #($4000 + (7 * 32) + 11)
        jsr DrawBG32x32Block

        lda #$C0
        ldx #($4000 + (11 * 32) + 11)
        jsr DrawBG32x32Block

        lda #$84
        ldx #($4000 + (7 * 32) + 17)
        jsr DrawBG32x32Block

        lda #$C4
        ldx #($4000 + (11 * 32) + 17)
        jsr DrawBG32x32Block

        ; --- D. Mesa de DJ no BG1 descida 16px (Row 14..21) com PRIORIDADE 1 ($30/$70) ---
        jsr DrawClubDJTable

        ; =====================================================================
        ;   7. DESENHA QUADRO INICIAL ANIMADO
        ; =====================================================================
        jsr DrawClubFrame0Elements

        ; Zera scroll horizontal; aplica +4px de scroll vertical fino no BG2
        stz BG1HOFS
        stz BG1HOFS
        stz BG1VOFS
        stz BG1VOFS

        stz BG2HOFS
        stz BG2HOFS
        lda #$FC
        sta BG2VOFS
        lda #$03
        sta BG2VOFS

        ; Ativa HDMA do degradê do teto
        jsr SetupClubSkyHDMA

        plp
        rts
.endproc

; -----------------------------------------------------------------------------
;   RestoreVaderNeckRow
; -----------------------------------------------------------------------------
.proc RestoreVaderNeckRow
        .a8
        .i16
        stx VMADDL
        lda #$42
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda #$43
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda #$43
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH

        lda #$42
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH
        rts
.endproc

; -----------------------------------------------------------------------------
;   RestoreFrontLeftVaderNeckRow / RestoreFrontRightVaderNeckRow
; -----------------------------------------------------------------------------
.proc RestoreFrontLeftVaderNeckRow
        .a8
        .i16
        ldx #($4000 + (16 * 32) + 6)
        stx VMADDL
        lda #$42
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda #$43
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        rts
.endproc

.proc RestoreFrontRightVaderNeckRow
        .a8
        .i16
        ldx #($4000 + (16 * 32) + 24)
        stx VMADDL
        lda #$43
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH

        lda #$42
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawFrontLeftHeadSafe
; -----------------------------------------------------------------------------
.proc DrawFrontLeftHeadSafe
        .a8
        .i16
        stz z:DP_TEMP_00
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        lda z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        rep #$20
        .a16
        lda z:DP_TEMP_02
        cmp #($4000 + (14 * 32))
        sep #$20
        .a8
        bcs @NextRow

        lda z:DP_TEMP_00
        clc
        adc #$02
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #$03
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

@NextRow:
        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawFrontRightHeadSafe
; -----------------------------------------------------------------------------
.proc DrawFrontRightHeadSafe
        .a8
        .i16
        stz z:DP_TEMP_00
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        rep #$20
        .a16
        lda z:DP_TEMP_02
        cmp #($4000 + (14 * 32))
        sep #$20
        .a8
        bcs @OnlyOuterCols

        ldx z:DP_TEMP_02
        stx VMADDL

        lda z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #$02
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #$03
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        bra @NextRow

@OnlyOuterCols:
        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #2
        tax
        sep #$20
        .a8
        stx VMADDL

        lda z:DP_TEMP_00
        clc
        adc #$02
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #$03
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

@NextRow:
        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubFrame0Elements
; -----------------------------------------------------------------------------
.proc DrawClubFrame0Elements
        .a8
        .i16
        lda z:DP_TEMP_00
        pha
        lda z:DP_TEMP_01
        pha
        lda z:DP_TEMP_02
        pha
        lda z:DP_TEMP_03
        pha
        lda z:DP_TEMP_04
        pha

        lda #CLUB_PAL_NORM
        sta z:DP_TEMP_04

        lda #$88
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        lda #$00
        ldx #($4800 + (9 * 32) + 2)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (8 * 32) + 8)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (8 * 32) + 20)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 26)
        jsr DrawBG32x32Block

        lda #$00
        ldx #($4000 + (12 * 32) + 1)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 27)
        jsr DrawBG32x32Block

        ldx #($4000 + (12 * 32) + 6)
        jsr DrawFrontLeftHeadSafe
        ldx #($4000 + (12 * 32) + 22)
        jsr DrawFrontRightHeadSafe

        pla
        sta z:DP_TEMP_04
        pla
        sta z:DP_TEMP_03
        pla
        sta z:DP_TEMP_02
        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubFrame1Elements
; -----------------------------------------------------------------------------
.proc DrawClubFrame1Elements
        .a8
        .i16
        lda z:DP_TEMP_00
        pha
        lda z:DP_TEMP_01
        pha
        lda z:DP_TEMP_02
        pha
        lda z:DP_TEMP_03
        pha
        lda z:DP_TEMP_04
        pha

        lda #CLUB_PAL_NORM
        sta z:DP_TEMP_04

        lda #$C8
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        lda #$00
        ldx #($4800 + (10 * 32) + 2)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 8)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 20)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (10 * 32) + 26)
        jsr DrawBG32x32Block

        lda #$00
        ldx #($4000 + (13 * 32) + 1)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (13 * 32) + 27)
        jsr DrawBG32x32Block

        ldx #($4000 + (13 * 32) + 6)
        jsr DrawFrontLeftHeadSafe
        ldx #($4000 + (13 * 32) + 22)
        jsr DrawFrontRightHeadSafe

        pla
        sta z:DP_TEMP_04
        pla
        sta z:DP_TEMP_03
        pla
        sta z:DP_TEMP_02
        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00
        rts
.endproc

; -----------------------------------------------------------------------------
;   UpdateClubBGNMI
; -----------------------------------------------------------------------------
.proc UpdateClubBGNMI
        .a8
        .i16
        lda Boss_Arena_Active
        bne @Continue
        jmp @Done

@Continue:
        inc Club_Anim_Timer
        lda Club_Anim_Timer
        cmp #14
        bcs @Continue2
        jmp @FinishVBlank

@Continue2:
        stz Club_Anim_Timer
        lda #$80
        sta VMAINC

        lda z:DP_TEMP_00
        pha
        lda z:DP_TEMP_01
        pha

        lda #CLUB_EMPTY_TILE
        sta z:DP_TEMP_00
        lda #CLUB_PAL_NORM
        sta z:DP_TEMP_01

        lda Club_Anim_Frame
        eor #$01
        sta Club_Anim_Frame
        beq @Frame0

        ; --- FRAME 1 ---
        ldx #($4800 + (9 * 32) + 2)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (8 * 32) + 8)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (8 * 32) + 20)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (9 * 32) + 26)
        ldy #4
        jsr ClearBGRowSpan

        ldx #($4000 + (12 * 32) + 1)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (12 * 32) + 27)
        ldy #4
        jsr ClearBGRowSpan

        ldx #($4000 + (12 * 32) + 6)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (12 * 32) + 22)
        ldy #4
        jsr ClearBGRowSpan

        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00

        jsr DrawClubFrame1Elements
        jmp @FinishVBlank

@Frame0:
        ; --- FRAME 0 ---
        ldx #($4800 + (13 * 32) + 2)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (12 * 32) + 8)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (12 * 32) + 20)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (13 * 32) + 26)
        jsr RestoreVaderNeckRow

        ldx #($4000 + (16 * 32) + 1)
        jsr RestoreVaderNeckRow
        ldx #($4000 + (16 * 32) + 27)
        jsr RestoreVaderNeckRow

        jsr RestoreFrontLeftVaderNeckRow
        jsr RestoreFrontRightVaderNeckRow

        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00

        jsr DrawClubFrame0Elements

@FinishVBlank:
        lda #$FC
        sta BG2VOFS
        lda #$03
        sta BG2VOFS
        jsr SetupClubSkyHDMA

@Done:
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubVaderBody
; -----------------------------------------------------------------------------
.proc DrawClubVaderBody
        .a8
        .i16
        lda #$40
        sta z:DP_TEMP_00
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ldx #0
@LeftHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #4
        bcc @LeftHalf

        ldx #3
@RightHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH
        dex
        bpl @RightHalf

        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubVaderBodyLeftEdge
; -----------------------------------------------------------------------------
.proc DrawClubVaderBodyLeftEdge
        .a8
        .i16
        lda #$40
        sta z:DP_TEMP_00
        ldx #($4000 + (16 * 32) + 0)
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ldx #1
@LeftHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #4
        bcc @LeftHalf

        ldx #3
@RightHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH
        dex
        bpl @RightHalf

        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubVaderBodyRightEdge
; -----------------------------------------------------------------------------
.proc DrawClubVaderBodyRightEdge
        .a8
        .i16
        lda #$40
        sta z:DP_TEMP_00
        ldx #($4000 + (16 * 32) + 25)
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ldx #0
@LeftHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #4
        bcc @LeftHalf

        ldx #3
@RightHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH
        dex
        cpx #1
        bcs @RightHalf

        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubDJTable
; -----------------------------------------------------------------------------
.proc DrawClubDJTable
        .a8
        .i16
        lda #$06
        sta z:DP_TEMP_00
        ldx #($4000 + (14 * 32) + 8)
        stx z:DP_TEMP_02
        ldy #8
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ldx #0
@LeftHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_PRIO
        sta VMDATAH
        inx
        cpx #8
        bcc @LeftHalf

        ldx #7
@RightHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_PRIO_H
        sta VMDATAH
        dex
        bpl @RightHalf

        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc

; =============================================================================
;   VARIÁVEIS WRAM DO SUBSISTEMA DE ARENA DE CHEFE
; =============================================================================
.segment "BSS"

Boss_Trans_Phase:  .res 1               ; 0 = Fade-Out, 1 = Load Arena, 2 = Fade-In
Boss_Trans_Fade:   .res 1               ; Brilho atual ($0F..$00)
Boss_Arena_Active: .res 1
Club_Anim_Timer:   .res 1
Club_Anim_Frame:   .res 1