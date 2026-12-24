.p816
.smart
.a8
.i16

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

.segment "CODE"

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

; -----------------------------------------------------------------------------
;   LoadBoss1ClubArena
; -----------------------------------------------------------------------------
.proc LoadBoss1ClubArena
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; 1. Pinta Cor $00 (Céu) com o Rosa da Boate ($651F)
        stz CGADD
        lda #$1F
        sta CGDATA
        lda #$65
        sta CGDATA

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
        ;   5. MONTA CENÁRIO ESTÁTICO NO BG2 (VRAM $4800)
        ; =====================================================================

        ; --- A. Pista Quadriculada (Rows 20..27, blocos 16x16 com tiles $04 e $24) ---
        ldx #($4800 + (20 * 32))
        stx VMADDL
        ldy #0                          ; Y = linha relativa (0..7)
@FloorRow:
        ldx #0                          ; X = coluna (0..31)
@FloorCol:
        ; Base do bloco 16x16: ((X >> 1) ^ (Y >> 1)) & 1 -> $04 (Preto) ou $24 (Branco)
        txa
        lsr
        sta z:DP_TEMP_00
        tya
        lsr
        eor z:DP_TEMP_00
        and #$01
        beq @IsBlackSquare
        lda #$24                        ; Branco
        bra @AddSubTileOffset
@IsBlackSquare:
        lda #$04                        ; Preto
@AddSubTileOffset:
        sta z:DP_TEMP_01
        ; Soma +1 se coluna ímpar (X & 1) e +$10 se linha ímpar (Y & 1)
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
        cpy #8
        bcc @FloorRow

        ; --- B. Corpos e Cabeças dos 2 DJs (32x32 = 4x4 tiles no BG2) ---
        lda #CLUB_PAL_NORM
        sta z:DP_TEMP_04

        ; DJ 1 (Esquerda): Cabeça $80 em (Col 11, Row 4), Corpo $C0 em (Col 11, Row 8)
        lda #$80
        ldx #($4800 + (4 * 32) + 11)
        jsr DrawBG32x32Block

        lda #$C0
        ldx #($4800 + (8 * 32) + 11)
        jsr DrawBG32x32Block

        ; DJ 2 (Direita): Cabeça $84 em (Col 17, Row 4), Corpo $C4 em (Col 17, Row 8)
        lda #$84
        ldx #($4800 + (4 * 32) + 17)
        jsr DrawBG32x32Block

        lda #$C4
        ldx #($4800 + (8 * 32) + 17)
        jsr DrawBG32x32Block

        ; --- C. Mesa de DJ (64x64 = 8x8 tiles a partir do $06, espelhada no meio) ---
        jsr DrawClubDJTable

        ; --- D. Corpos dos VaderCrabs da Multidão (64x32 = 8x4 tiles, fundo antes da frente) ---
        ldx #($4800 + (14 * 32) + 0)    ; Vader 1 Esq-Fundo  (Col 0..7,   Row 14..17)
        jsr DrawClubVaderBody
        ldx #($4800 + (14 * 32) + 24)   ; Vader 4 Dir-Fundo  (Col 24..31, Row 14..17)
        jsr DrawClubVaderBody
        ldx #($4800 + (16 * 32) + 2)    ; Vader 2 Esq-Frente (Col 2..9,   Row 16..19)
        jsr DrawClubVaderBody
        ldx #($4800 + (16 * 32) + 22)   ; Vader 3 Dir-Frente (Col 22..29, Row 16..19)
        jsr DrawClubVaderBody

        ; =====================================================================
        ;   6. DESENHA QUADRO INICIAL ANIMADO NO BG1 (VRAM $4000)
        ; =====================================================================
        jsr DrawClubFrame0Elements

        ; Zera scroll de BG1 e BG2 para tela fixa
        stz BG1HOFS
        stz BG1HOFS
        stz BG2HOFS
        stz BG2HOFS

        plp
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubFrame0Elements: Desenha globo ($88) e cabeças dos VaderCrabs (Frame 0)
;   Cabeças centralizadas com corpos de 64px (Col_Cabeca = Col_Corpo + 2)
;   Preserva DP_TEMP_00..04 para segurança tanto no Load quanto no NMI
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

        ; Globo de Boate ($88) no topo central (Col 14..17, Row 1..4)
        lda #$88
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        ; Cabeças dos 4 VaderCrabs ($00) na posição normal (fundo antes da frente)
        lda #$00
        ldx #($4000 + (10 * 32) + 2)    ; Vader 1 Esq-Fundo  (Col 2..5,   Row 10..13)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (10 * 32) + 26)   ; Vader 4 Dir-Fundo  (Col 26..29, Row 10..13)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 4)    ; Vader 2 Esq-Frente (Col 4..7,   Row 12..15)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 24)   ; Vader 3 Dir-Frente (Col 24..27, Row 12..15)
        jsr DrawBG32x32Block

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
;   DrawClubFrame1Elements: Desenha globo ($C8) e cabeças abaixadas (Frame 1)
;   Preserva DP_TEMP_00..04 para segurança no NMI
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

        ; Globo Brilho 2 ($C8)
        lda #$C8
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        ; Cabeças 1 tile mais baixas (bate-cabeça!, fundo antes da frente)
        lda #$00
        ldx #($4000 + (11 * 32) + 2)    ; Vader 1 Esq-Fundo  (Col 2..5,   Row 11..14)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 26)   ; Vader 4 Dir-Fundo  (Col 26..29, Row 11..14)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (13 * 32) + 4)    ; Vader 2 Esq-Frente (Col 4..7,   Row 13..16)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (13 * 32) + 24)   ; Vader 3 Dir-Frente (Col 24..27, Row 13..16)
        jsr DrawBG32x32Block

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
;   UpdateClubBGNMI: Animação do globo e plateia no V-Blank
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
        cmp #14                         ; Velocidade da batida (~128 BPM)
        bcs @Continue2
        jmp @Done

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

        ; --- FRAME 1: Apaga linha superior das cabeças antigas e desenha Frame 1 ---
        ldx #($4000 + (10 * 32) + 2)    ; Vader 1 (Row 10, Col 2..5)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (10 * 32) + 26)   ; Vader 4 (Row 10, Col 26..29)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (12 * 32) + 4)    ; Vader 2 (Row 12, Col 4..7)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (12 * 32) + 24)   ; Vader 3 (Row 12, Col 24..27)
        ldy #4
        jsr ClearBGRowSpan

        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00

        jsr DrawClubFrame1Elements
        rts

@Frame0:
        ; --- FRAME 0: Apaga linha inferior das cabeças abaixadas e desenha Frame 0 ---
        ldx #($4000 + (14 * 32) + 2)    ; Vader 1 (Row 14, Col 2..5)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (14 * 32) + 26)   ; Vader 4 (Row 14, Col 26..29)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (16 * 32) + 4)    ; Vader 2 (Row 16, Col 4..7)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (16 * 32) + 24)   ; Vader 3 (Row 16, Col 24..27)
        ldy #4
        jsr ClearBGRowSpan

        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00

        jsr DrawClubFrame0Elements

@Done:
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClubVaderBody: Desenha corpo 64x32 (8x4 tiles) usando $40..$43 na esq
;                      e espelho H-Flip ($43..$40) na dir
;   Entrada: X (16-bit) = Endereço VRAM do canto sup-esq
; -----------------------------------------------------------------------------
.proc DrawClubVaderBody
        .a8
        .i16
        lda #$40                        ; Tile inicial do corpo (Row 4, Col 0 no YY-CHR)
        sta z:DP_TEMP_00
        stx z:DP_TEMP_02
        ldy #4                          ; 4 linhas (32px de altura)
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ; 4 tiles da metade esquerda (offsets 0..3 normal)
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

        ; 4 tiles da metade direita (offsets 3..0 com H-Flip)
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
;   DrawClubDJTable: Desenha a mesa 64x64 (16x8 tiles) em Col 8..23, Row 12..19
;   Metade esquerda (8x8 tiles a partir de $06) + Metade direita espelhada
; -----------------------------------------------------------------------------
.proc DrawClubDJTable
        .a8
        .i16
        lda #$06                        ; Tile inicial da mesa (Col 6, Row 0 no YY-CHR)
        sta z:DP_TEMP_00
        ldx #($4800 + (12 * 32) + 8)
        stx z:DP_TEMP_02
        ldy #8                          ; 8 linhas (64px)
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ; 8 tiles da metade esquerda (offsets 0..7)
        ldx #0
@LeftHalf:
        txa
        clc
        adc z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH
        inx
        cpx #8
        bcc @LeftHalf

        ; 8 tiles da metade direita (offsets 7..0 com H-Flip)
        ldx #7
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

; =============================================================================
;   VARIÁVEIS WRAM DO SUBSISTEMA DE ARENA DE CHEFE
; =============================================================================
.segment "BSS"

Boss_Trans_Phase:  .res 1               ; 0 = Fade-Out, 1 = Load Arena, 2 = Fade-In
Boss_Trans_Fade:   .res 1               ; Brilho atual ($0F..$00)
Boss_Arena_Active: .res 1
Club_Anim_Timer:   .res 1
Club_Anim_Frame:   .res 1