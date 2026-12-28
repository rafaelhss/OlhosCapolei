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
.INCLUDE "ChemicalBoss.inc"
.INCLUDE "Altern8Boss.inc"        



.import RobotsData
.import Altern8Data                     ; <--  tileset 8KB do Boss 2 (ou o nome do seu label)
.import InitAltern8Boss                 ; <--  inicialização das variáveis WRAM do Boss 2

.import Game_State
.import Camera_X
.import Camera_Lock_X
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

.import Go_Quote_Mode, Go_Sign_Timer, Go_Sign_Dirty
.import Current_Stage, InitDemo
.import Victory_Summary_Drawn

.import Stage1_Boss_Script
.import Stage2_Boss_Script
.import HideUnusedOAMSlots
.import HUDBG3_CHR


.segment "RODATA"

CLUB_EMPTY_TILE = $FF
CLUB_PAL_NORM   = $10                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, Normal
CLUB_PAL_HFLIP  = $50                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, H-Flip
CLUB_PAL_PRIO   = $30                   ; Paleta BG 4 (CGRAM $40), Prioridade 1, Normal
CLUB_PAL_PRIO_H = $70                   ; Paleta BG 4 (CGRAM $40), Prioridade 1, H-Flip

; Tabela HDMA (Canal 6, Modo $00 -> COLDATA $2132)
; Usa COLDATA ($2132) somado APENAS ao Backdrop (CGADSUB = $20):
; Nunca toca na CGRAM, preservando 100% das paletas do Hero, HUD, Crabs e Caixas!
Club_Sky_HDMA_Table:
        .byte 16, $E5   ; Linhas   0.. 15: COLDATA Cinza R=G=B=9
        .byte 16, $E4   ; Linhas  16.. 31: COLDATA Cinza R=G=B=8
        .byte 16, $E3   ; Linhas  32.. 47: COLDATA Cinza R=G=B=7
        .byte 16, $E2   ; Linhas  48.. 63: COLDATA Cinza R=G=B=6
        .byte 16, $E1   ; Linhas  64.. 79: COLDATA Cinza R=G=B=5
        .byte 16, $E0   ; Linhas  80.. 95: COLDATA Cinza R=G=B=4
        .byte 16, $E0   ; Linhas  96..111: COLDATA Cinza R=G=B=3
        .byte 16, $E0   ; Linhas 112..127: COLDATA Cinza R=G=B=2
        .byte 16, $E0   ; Linhas 128..143: COLDATA Cinza R=G=B=1
        .byte 16, $E0   ; Linhas 144..159: COLDATA Cinza R=G=B=0
        .byte 64, $E0   ; Linhas 160..223: COLDATA Preto puro (R=G=B=0)
        .byte $00       ; Fim da tabela HDMA



.segment "CODE"

; -----------------------------------------------------------------------------
;   SetupClubSkyHDMA: Configura Canal 6 de HDMA em COLDATA ($2132)
; -----------------------------------------------------------------------------
.proc SetupClubSkyHDMA
        .a8
        .i16
        stz CGSWSEL                      ; Direct color off, sub-screen fixed color
        lda #$20                        ; Bit 5 = Backdrop enable; Bits 0..4 = 0 (não afeta BG/OBJ!)
        sta CGADSUB

        lda #$00                        ; Transfer Mode 0: 1 byte -> $2132
        sta DMAP6
        lda #$32                        ; PPU Register $2132 (COLDATA)
        sta BBAD6
        ldx #.loword(Club_Sky_HDMA_Table)
        stx A1T6L
        lda #^Club_Sky_HDMA_Table
        sta A1T6B                       ; Registrador definido em Registers.inc ($4364)
        lda #$40                        ; Ativa Canal 6 de HDMA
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
        sep #$20
        .a8

        lda Current_Stage
        cmp #STAGE_2
        beq @UseStage2BossScript
        rep #$20
        .a16
        lda #.loword(Stage1_Boss_Script)
        sta Stage_Script_Ptr
        sep #$20
        .a8
        bra @AfterBossScriptSelect

@UseStage2BossScript:
        rep #$20
        .a16
        lda #.loword(Stage2_Boss_Script)
        sta Stage_Script_Ptr
        sep #$20
        .a8

@AfterBossScriptSelect:
        lda #145

        sta BigHero + BigHeroStruct::Y_Pos
        lda #1
        sta BigHero + BigHeroStruct::Facing
        lda #STATE_WALKING
        STA BigHero + BigHeroStruct::State
        
        LDA BigHero + BigHeroStruct::Max_HP
        sta BigHero + BigHeroStruct::HP

        ; Carrega cenário da Boate (Fundo Preto + Degradê COLDATA + Pista Quadriculada)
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
        ;    O degradê cinza escuro do teto é somado por cima via COLDATA ($2132)!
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
        BCC @LoadBoateTiles
        


        ; 3B. Envia tiles do Chefe (8192 bytes = 256 tiles) para VRAM $1000 (Página 1 de Sprites OBJ)
        ldx #$1000
        stx VMADDL

        lda Current_Stage
        cmp #STAGE_2
        beq @LoadAltern8Tiles

        ldx #0
@LoadRobotsTiles:
        lda f:RobotsData, x
        sta VMDATAL
        inx
        lda f:RobotsData, x
        sta VMDATAH
        inx
        cpx #8192
        bcc @LoadRobotsTiles
        bra @AfterLoadBossTiles

@LoadAltern8Tiles:
        ldx #0
@LoadAltern8Loop:
        lda f:Altern8Data, x
        sta VMDATAL
        inx
        lda f:Altern8Data, x
        sta VMDATAH
        inx
        cpx #8192
        bcc @LoadAltern8Loop

@AfterLoadBossTiles:

        
        ; 3C. Na Arena 2.5 (STAGE_2), recarrega tiles $A0..$FF de HUDBG3_CHR em VRAM $6500
        lda Current_Stage
        cmp #STAGE_2
        bne @SkipStage2BG3Reload

        ldx #$6500                      ; VRAM $6000 + ($A0 * 8 words) = $6500
        stx VMADDL
        ldx #($A0 * 16)                 ; Offset byte $0A00 em HUDBG3_CHR
@LoadStage2PortraitTiles:
        lda f:HUDBG3_CHR, x
        sta VMDATAL
        inx
        lda f:HUDBG3_CHR, x
        sta VMDATAH
        inx
        cpx #($100 * 16)                ; Até o fim de $FF (4096 bytes)
        bcc @LoadStage2PortraitTiles

@SkipStage2BG3Reload:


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
        ;      BG2VOFS = 4px de scroll fino para baixo:
        ;      - Crabs Inner (Row 8..15 + 4px = Y 68..131) -> afastados 16px p/ bordas e +4px abaixo
        ;      - Crabs Outer (Row 9..16 + 4px = Y 76..139) -> mesmo X e +12px (~10px) abaixo
        ; =====================================================================

        ; --- A. Pista Quadriculada (Rows 20..28 para cobrir os 4px de BG2VOFS) ---
        ldx #($4800 + (20 * 32))
        stx VMADDL
        ldy #0                          ; Y = linha relativa (0..8)
@FloorRow:
        ldx #0                          ; X = coluna (0..31)
@FloorCol:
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
        ; 1) Outer (mesmo X: Col 0 e Col 24; descem +1 row = Row 13..16, +4px VOFS = +12px)
        ldx #($4800 + (13 * 32) + 0)
        jsr DrawClubVaderBody
        ldx #($4800 + (13 * 32) + 24)
        jsr DrawClubVaderBody

        ; 2) Inner (afastados 16px = 2 cols p/ bordas: Col 6 e Col 18; Row 12..15, +4px VOFS = +4px)
        ldx #($4800 + (12 * 32) + 6)
        jsr DrawClubVaderBody
        ldx #($4800 + (12 * 32) + 18)
        jsr DrawClubVaderBody

        ; =====================================================================
        ;   6. MONTA CENÁRIO NO BG1 (VRAM $4000)
        ;      - 4 Crabs da Fila de Baixo (2 Inner + 2 Outer nas bordas) com PRIO 0
        ;      - 2 DJs + Mesa de DJ (descida 16px -> Row 14..21) com PRIO 1 ($30)
        ; =====================================================================

        ; --- A. Corpos dos 2 Crabs Inner da Fila de Baixo no BG1 ($4000, Prio 0) ---
        ldx #($4000 + (16 * 32) + 4)    ; Esq-Frente-Inner (Col 4..11, Row 16..19)
        jsr DrawClubVaderBody
        ldx #($4000 + (16 * 32) + 20)   ; Dir-Frente-Inner (Col 20..27, Row 16..19)
        jsr DrawClubVaderBody

        ; --- B. Corpos dos 2 Crabs Outer da Fila de Baixo (1 tile fora da tela) ---
        jsr DrawClubVaderBodyLeftEdge   ; Esq-Frente-Outer (Col 0..6, Row 16..19)
        jsr DrawClubVaderBodyRightEdge  ; Dir-Frente-Outer (Col 25..31, Row 16..19)

        
        ; --- C. Corpos e Cabeças dos 2 DJs no BG1 com PRIORIDADE 1 ($30) ---
        ; --- C. DJ(s) no BG1 com PRIORIDADE 1 ($30) ---
        lda #CLUB_PAL_PRIO
        sta z:DP_TEMP_04

        lda Current_Stage
        cmp #STAGE_2
        beq @DrawSingleStage2DJ

        ; Arena 1.5: 2 DJs (Col 11..14 e Col 17..20, Row 7..14)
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
        bra @AfterDrawDJs

@DrawSingleStage2DJ:
        ; Arena 2.5: 1 único DJ 32x64 centralizado (Col 14..17, Row 7..14)
        ; Blocos 16x16: $8C,$8E (Row 7..8), $AC,$AE (Row 9..10), $CC,$CE (Row 11..12), $EC,$EE (Row 13..14)
        lda #$8C
        ldx #($4000 + (7 * 32) + 14)
        jsr DrawBG32x32Block

        lda #$CC
        ldx #($4000 + (11 * 32) + 14)
        jsr DrawBG32x32Block

@AfterDrawDJs:


        ; --- D. Mesa de DJ no BG1 descida 16px (Row 14..21) com PRIORIDADE 1 ($30/$70) ---
        jsr DrawClubDJTable

        ; =====================================================================
        ;   7. DESENHA QUADRO INICIAL ANIMADO (Globo + 4 Cabeças BG2 + 4 Cabeças BG1)
        ; =====================================================================
        jsr DrawClubFrame0Elements

        ; Zera scroll horizontal; aplica +4px de scroll vertical fino no BG2
        stz BG1HOFS
        stz BG1HOFS
        stz BG1VOFS
        stz BG1VOFS

        stz BG2HOFS
        stz BG2HOFS
        lda #$FC                        ; -4 em 10-bit signed ($03FC) = desloca BG2 4px para baixo
        sta BG2VOFS
        lda #$03
        sta BG2VOFS

        ; Ativa o degradê HDMA (Preto embaixo -> Cinza escuro no teto)
        jsr SetupClubSkyHDMA

        ; Inicializa apenas o Chefe da fase atual
        lda Current_Stage
        cmp #STAGE_2
        beq @InitBoss2

        jsr InitChemicalBosses
        bra @DoneLoadArena

@InitBoss2:
        jsl InitAltern8Boss

@DoneLoadArena:
        plp
        rts
.endproc


; -----------------------------------------------------------------------------
;   RestoreVaderNeckRow: Restaura os 4 tiles centrais da linha de cima do
;   corpo ($42, $43, $43+HFlip, $42+HFlip) quando a cabeça sobe
;   Entrada: X (16-bit) = Endereço VRAM da linha (Row_Corpo, Col_Cabeca)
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
;   RestoreFrontLeftVaderNeckRow / RestoreFrontRightVaderNeckRow:
;   Restaura apenas os 2 tiles externos dos Crabs Inner da frente (Col 6..7 e
;   Col 24..25) para não sobrescrever a Mesa de DJ (Col 8..23, Row 14..21)!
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
;   DrawFrontLeftHeadSafe: Desenha cabeça esquerda Inner do BG1 (Col 6..9)
;   - Nas linhas acima da mesa (< Row 14, i.e., endereço < $41C0): desenha 4 colunas (Col 6..9)
;   - Nas linhas da mesa (>= Row 14, i.e., endereço >= $41C0): desenha apenas Col 6..7
;   Entrada: X = Endereço VRAM do canto sup-esq (Col 6, Row 12 ou 13)
; -----------------------------------------------------------------------------
.proc DrawFrontLeftHeadSafe
        .a8
        .i16
        stz z:DP_TEMP_00                ; Tile base $00
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        ; Col 6 ($00) e Col 7 ($01) sempre desenham
        lda z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        ; Verifica se a linha atual está acima da mesa (< $4000 + 14*32 = $41C0)
        rep #$20
        .a16
        lda z:DP_TEMP_02
        cmp #($4000 + (14 * 32))
        sep #$20
        .a8
        bcs @NextRow                    ; Se Row >= 14, não sobrescreve a mesa em Col 8..9!

        ; Acima da mesa (Row 12 ou 13): desenha também Col 8 ($02) e Col 9 ($03)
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
;   DrawFrontRightHeadSafe: Desenha cabeça direita Inner do BG1 (Col 22..25)
;   - Nas linhas acima da mesa (< Row 14): desenha 4 colunas (Col 22..25)
;   - Nas linhas da mesa (>= Row 14): desenha apenas Col 24..25
;   Entrada: X = Endereço VRAM do canto sup-esq (Col 22, Row 12 ou 13)
; -----------------------------------------------------------------------------
.proc DrawFrontRightHeadSafe
        .a8
        .i16
        stz z:DP_TEMP_00                ; Tile base $00
        stx z:DP_TEMP_02
        ldy #4
@RowLoop:
        ; Verifica se a linha atual está acima da mesa (< $4000 + 14*32 = $41C0)
        rep #$20
        .a16
        lda z:DP_TEMP_02
        cmp #($4000 + (14 * 32))
        sep #$20
        .a8
        bcs @OnlyOuterCols              ; Se Row >= 14, pula Col 22..23 (mesa)

        ; Acima da mesa (Row 12 ou 13): desenha todas as 4 colunas (Col 22..25)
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
        ; Na altura da mesa (Row >= 14): começa em Col 24 (z:DP_TEMP_02 + 2)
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
;   DrawClubFrame0Elements: Desenha globo ($88), 4 cabeças no BG2 e 4 no BG1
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

        ; Globo de Boate ($88) no topo central do BG1 (Col 14..17, Row 1..4)
        lda #$88
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        ; 4 Cabeças da Fila de Trás no BG2 ($4800):
        ; - Outer (mesmo X: Col 2 e Col 26; Row 9..12 + 4px VOFS = desce ~10-12px)
        ; - Inner (afastados 16px: Col 8 e Col 20; Row 8..11 + 4px VOFS = desce 4px)
        lda #$00
        ldx #($4800 + (9 * 32) + 2)     ; Esq-Outer (Col 2..5,   Row 9..12)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (8 * 32) + 8)     ; Esq-Inner (Col 8..11,  Row 8..11)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (8 * 32) + 20)    ; Dir-Inner (Col 20..23, Row 8..11)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 26)    ; Dir-Outer (Col 26..29, Row 9..12)
        jsr DrawBG32x32Block

        ; 2 Cabeças Outer da Fila de Baixo no BG1 ($4000, Row 12..15)
        lda #$00
        ldx #($4000 + (12 * 32) + 1)    ; Esq-Frente-Outer (Col 1..4,   Row 12..15)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (12 * 32) + 27)   ; Dir-Frente-Outer (Col 27..30, Row 12..15)
        jsr DrawBG32x32Block

        ; 2 Cabeças Inner da Fila de Baixo no BG1 ($4000, Row 12..15)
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
;   DrawClubFrame1Elements: Desenha globo ($C8) e cabeças abaixadas (Frame 1)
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

        ; Globo Brilho 2 ($C8) no BG1
        lda #$C8
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawBG32x32Block

        ; 4 Cabeças da Fila de Trás abaixadas 1 tile no BG2 ($4800)
        lda #$00
        ldx #($4800 + (10 * 32) + 2)    ; Esq-Outer (Col 2..5,   Row 10..13)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 8)     ; Esq-Inner (Col 8..11,  Row 9..12)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (9 * 32) + 20)    ; Dir-Inner (Col 20..23, Row 9..12)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4800 + (10 * 32) + 26)   ; Dir-Outer (Col 26..29, Row 10..13)
        jsr DrawBG32x32Block

        ; 2 Cabeças Outer da Fila de Baixo abaixadas 1 tile no BG1 ($4000, Row 13..16)
        lda #$00
        ldx #($4000 + (13 * 32) + 1)    ; Esq-Frente-Outer (Col 1..4,   Row 13..16)
        jsr DrawBG32x32Block
        lda #$00
        ldx #($4000 + (13 * 32) + 27)   ; Dir-Frente-Outer (Col 27..30, Row 13..16)
        jsr DrawBG32x32Block

        ; 2 Cabeças Inner da Fila de Baixo abaixadas 1 tile no BG1 ($4000, Row 13..16)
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
;   UpdateClubBGNMI: Animação do globo e plateia no V-Blank + Mantém HDMA ativo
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

        ; --- FRAME 1: Apaga linha superior das cabeças ---
        ldx #($4800 + (9 * 32) + 2)     ; Esq-Outer BG2 (Row 9, Col 2..5)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (8 * 32) + 8)     ; Esq-Inner BG2 (Row 8, Col 8..11)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (8 * 32) + 20)    ; Dir-Inner BG2 (Row 8, Col 20..23)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4800 + (9 * 32) + 26)    ; Dir-Outer BG2 (Row 9, Col 26..29)
        ldy #4
        jsr ClearBGRowSpan

        ; Apaga cabeças Outer da Fila de Baixo no BG1 (Col 1..4 e Col 27..30)
        ldx #($4000 + (12 * 32) + 1)
        ldy #4
        jsr ClearBGRowSpan
        ldx #($4000 + (12 * 32) + 27)
        ldy #4
        jsr ClearBGRowSpan

        ; Apaga as 4 colunas de Row 12 dos Inner no BG1 (pois Row 12 está acima da Mesa!)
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
        ; --- FRAME 0: Restaura pescoço/ombro dos corpos ---
        ldx #($4800 + (13 * 32) + 2)    ; Esq-Outer BG2 (Row 13, Col 2..5)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (12 * 32) + 8)    ; Esq-Inner BG2 (Row 12, Col 8..11)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (12 * 32) + 20)   ; Dir-Inner BG2 (Row 12, Col 20..23)
        jsr RestoreVaderNeckRow
        ldx #($4800 + (13 * 32) + 26)   ; Dir-Outer BG2 (Row 13, Col 26..29)
        jsr RestoreVaderNeckRow

        ; Restaura pescoço dos 2 Crabs Outer da Fila de Baixo no BG1 (Row 16, Col 1..4 e Col 27..30)
        ldx #($4000 + (16 * 32) + 1)
        jsr RestoreVaderNeckRow
        ldx #($4000 + (16 * 32) + 27)
        jsr RestoreVaderNeckRow

        ; Restaura pescoço seguro dos 2 Crabs Inner da Fila de Baixo no BG1 (Row 16, Col 6..7 e 24..25)
        jsr RestoreFrontLeftVaderNeckRow
        jsr RestoreFrontRightVaderNeckRow

        pla
        sta z:DP_TEMP_01
        pla
        sta z:DP_TEMP_00

        jsr DrawClubFrame0Elements

@FinishVBlank:
        ; Mantém HDMA de COLDATA ($2132) ativo e reforça BG2VOFS (+4px)
        lda #$FC
        sta BG2VOFS
        lda #$03
        sta BG2VOFS
        jsr SetupClubSkyHDMA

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
;   DrawClubVaderBodyLeftEdge: Desenha corpo na borda esquerda (Col 0..6, Row 16..19),
;   cortando apenas a 1ª coluna ($40) para não vazar para a borda direita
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

        ; 3 tiles da esquerda (offsets 1..3 normal)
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

        ; 4 tiles da direita (offsets 3..0 com H-Flip)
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
;   DrawClubVaderBodyRightEdge: Desenha corpo na borda direita (Col 25..31, Row 16..19),
;   cortando apenas a última coluna ($40+HFlip) para não dar wrap na VRAM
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

        ; 4 tiles da esquerda (offsets 0..3 normal)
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

        ; 3 tiles da direita (offsets 3..1 com H-Flip)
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
;   DrawClubDJTable: Desenha a mesa 64x64 (16x8 tiles) no BG1 ($4000)
;                    descida 16px -> Col 8..23, Row 14..21 com PRIORIDADE 1 ($30/$70)
; -----------------------------------------------------------------------------
.proc DrawClubDJTable
        .a8
        .i16
        lda #$06                        ; Tile inicial da mesa (Col 6, Row 0 no YY-CHR)
        sta z:DP_TEMP_00
        ldx #($4000 + (14 * 32) + 8)    ; Row 14 (desceu 16px em relação à Row 12)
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
        lda #CLUB_PAL_PRIO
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

.proc StartBossVictory
        .a8
        .i16
        lda #GAME_STATE_BOSS_VICTORY
        STA Game_State
        
        stz Boss_Arena_Active
      
        ; Ativa a Britney (Quote 7: "STRONGER THAN YESTERDAY!")
        lda #7
        sta Go_Quote_Mode
        lda #$FF
        sta Go_Sign_Timer
        lda #1
        sta Go_Sign_Dirty
        rtl
.endproc

.proc UpdateBossVictory
        .a8
        .i16


        ldx #0
        jsr DrawBigHero
        jsr HideUnusedOAMSlots

        ; Verifica se o jogador apertou START para ir para a Fase 2
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @Done



        ; Limpa estado da Britney, da arena e do escurecimento, e inicia Fase 2!
        stz Go_Sign_Timer
        stz Go_Sign_Dirty
        stz Boss_Arena_Active
        stz Victory_Summary_Drawn
        lda #$E0
        sta COLDATA                     ; Zera subtração de cor antes da Fase 2


        lda #$80                        ; Forced Blank seguro para InitDemo
        sta INIDISP
        stz NMITIMEN

        LDA Current_Stage
        cmp #STAGE_2
        beq @AdvanceToStage3
        lda #STAGE_2
        bra @StoreNextStage
@AdvanceToStage3:
        lda #STAGE_3
@StoreNextStage:
        sta Current_Stage
        lda #GAME_STATE_PLAYING
        sta Game_State
        jsr InitDemo


        lda #1
        sta HUD_Dirty_Flag
@Done:
        rts
.endproc







;

; =============================================================================
;   VARIÁVEIS WRAM DO SUBSISTEMA DE ARENA DE CHEFE
; =============================================================================
.segment "BSS"

Boss_Trans_Phase:  .res 1               ; 0 = Fade-Out, 1 = Load Arena, 2 = Fade-In
Boss_Trans_Fade:   .res 1               ; Brilho atual ($0F..$00)
Boss_Arena_Active: .res 1
Club_Anim_Timer:   .res 1
Club_Anim_Frame:   .res 1

