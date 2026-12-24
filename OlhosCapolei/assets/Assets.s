; -----------------------------------------------------------------------------
;   File: Assets.s
;   Description: Creates a segment for all assets and exports symbols to make
;   them accessible to other parts of the project.
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     SpriteData
.export     VaderData
.export     ColorData
.export     BackgroundData
.export BuildTestBackgrounds
.export Test_BG_Palettes
.export Test_BG_Tiles

.export BritneySnes_CHR
.export BritneySnes_PAL

.export HUDBG3_CHR
.export HUDBG3_PAL
.export BoateData, BoatePal

;-------------------------------------------------------------------------------

.INCLUDE "Registers.inc"
.INCLUDE "PPU.inc"
.include "GameConstants.inc"



;----- Assset Data -------------------------------------------------------------

.segment "BGDATA"
BoateData: .INCBIN "club_bg2.chr"             ; Folha única 8 KB (256 tiles 4bpp)
BoatePal: .incbin "club_bg2.pal", 0, 96      ; Primeiras 3 paletas de 16 cores (96 bytes)

.segment "SPRITEDATA"
SpriteData: .incbin "SpritesBig11.vra"
VaderData: .incbin "VaderSprites11.vra"
ColorData:  .incbin "SpritesBig8c.pal"
BackgroundData: .INCBIN "Background.pal"


; Tileset 2BPP do BG3 ($00..$BF = 192 tiles = 3072 bytes: alfabeto + UI + Britney 64x64)
HUDBG3_CHR:      .incbin "hudbg3.chr"
; Paleta 2BPP do BG3 (primeiros 16 bytes = Sub-paleta 0 Fonte + Sub-paleta 1/2 Britney)
HUDBG3_PAL:      .incbin "hudbg3c.pal", 0, 16


BritneySnes_CHR: .incbin "britney_snes.chr", 0, 4096   ; Carrega apenas os 4 KB usados (64x128)
BritneySnes_PAL: .incbin "britney_snesc.pal"




.export Techno_Big_Tiles
.export LoadBoss1ClubArena

; Na seção .segment "SPRITEDATA" (logo após Britney_PAL):
Techno_Big_Tiles:
        ; --- 'T' ($98, $99, $9A, $9B) ---
        .byte $00,$FF, $7F,$80, $7F,$80, $7F,$80, $03,$FC, $03,$04, $03,$04, $03,$04
        .byte $00,$FF, $FE,$01, $FE,$01, $FE,$01, $C0,$3F, $C0,$20, $C0,$20, $C0,$20
        .byte $03,$04, $03,$04, $03,$04, $03,$04, $03,$04, $03,$04, $00,$07, $00,$00
        .byte $C0,$20, $C0,$20, $C0,$20, $C0,$20, $C0,$20, $C0,$20, $00,$E0, $00,$00

        ; --- 'E' ($9C, $9D, $9E, $9F) ---
        .byte $00,$FF, $7F,$80, $7F,$80, $7F,$80, $78,$87, $78,$80, $7F,$80, $7F,$80
        .byte $00,$FF, $FE,$01, $FE,$01, $FE,$01, $00,$FF, $00,$00, $F8,$07, $F8,$07
        .byte $78,$87, $78,$80, $78,$80, $7F,$80, $7F,$80, $7F,$80, $00,$FF, $00,$00
        .byte $00,$FF, $00,$00, $00,$00, $FE,$01, $FE,$01, $FE,$01, $00,$FF, $00,$00

        ; --- 'C' ($A0, $A1, $A2, $A3) ---
        .byte $00,$3F, $1F,$E0, $3F,$C0, $7F,$80, $78,$87, $78,$80, $78,$80, $78,$80
        .byte $00,$FC, $F8,$07, $FC,$03, $FE,$01, $1E,$E1, $00,$1F, $00,$00, $00,$00
        .byte $78,$80, $78,$80, $78,$80, $78,$87, $7F,$80, $3F,$C0, $1F,$E0, $00,$3F
        .byte $00,$00, $00,$00, $00,$1F, $1E,$E1, $FE,$01, $FC,$03, $F8,$07, $00,$FC

        ; --- 'H' ($A4, $A5, $A6, $A7) ---
        .byte $00,$7C, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $3F,$40, $3F,$40
        .byte $00,$3E, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $FC,$02, $FC,$02
        .byte $3F,$40, $3C,$43, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $00,$7C, $00,$00
        .byte $FC,$02, $3C,$C2, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $00,$3E, $00,$00

        ; --- 'N' ($A8, $A9, $AA, $AB) ---
        .byte $00,$7E, $3E,$41, $3F,$40, $3F,$40, $3D,$42, $3C,$43, $3C,$42, $3C,$42
        .byte $00,$3E, $3C,$42, $3C,$42, $3C,$42, $3C,$C2, $BC,$42, $FC,$02, $FC,$02
        .byte $3C,$42, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $3C,$42, $00,$7C, $00,$00
        .byte $FC,$02, $7C,$82, $3C,$C2, $3C,$42, $3C,$42, $3C,$42, $00,$3E, $00,$00

        ; --- 'O' ($AC, $AD, $AE, $AF) ---
        .byte $00,$3F, $1F,$E0, $3F,$C0, $7F,$80, $78,$87, $78,$80, $78,$80, $78,$80
        .byte $00,$FC, $F8,$07, $FC,$03, $FE,$01, $1E,$E1, $1E,$E1, $1E,$E1, $1E,$E1
        .byte $78,$80, $78,$80, $78,$80, $78,$87, $7F,$80, $3F,$C0, $1F,$E0, $00,$3F
        .byte $1E,$E1, $1E,$E1, $1E,$E1, $1E,$E1, $FE,$01, $FC,$03, $F8,$07, $00,$FC


Club_Checker_Tiles:
    ; --- TILE 3: Quadrado Preto Sólido (Cor 2 da Paleta 1 = Preto $0000) ---
    .byte $00,$FF, $00,$FF, $00,$FF, $00,$FF, $00,$FF, $00,$FF, $00,$FF, $00,$FF
    .res 16, $00

    ; --- TILE 4: Quadrado Branco Sólido (Cor 3 da Paleta 1 = Branco $7FFF) ---
    .byte $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF, $FF,$FF
    .res 16, $00

.segment "RODATA"

CLUB_EMPTY_TILE = $FF
CLUB_PAL_NORM   = $10                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, Normal
CLUB_PAL_HFLIP  = $50                   ; Paleta BG 4 (CGRAM $40), Prioridade 0, H-Flip


;-------------------------------------------------------------------------------
; =============================================================================
; DADOS DE TESTE PARA BACKGROUND (4BPP = 32 BYTES POR TILE)
; =============================================================================
Test_BG_Palettes:
    ; Paleta 0 (BG1 - Rua)
    .word $6739     ; Cor 0: Céu (#CCCCCC)
    .word $19B3     ; Cor 1: Rua (#9E6831)
    .word $19B0     ; Cor 2: Entre tijolos da rua (#9E6831)
    .word $112D     ; Cor 3: Faixa da rua (#6E471F)
    .res 24, $00    ; Completa os 32 bytes da Paleta 0

    ; Paleta 1 (BG2 - Prédios)
    .word $0000     ; Cor 0: Transparente
    .word $0000     ; Cor 1: Prédio - tijolo (#666666)
    .word $318C     ; Cor 2: Prédio - entre tijolos (#000000)
    .word $7FFF     ; Cor 3: Branco (opcional/extra)
    .res 24, $00    ; Completa os 32 bytes da Paleta 1


Test_BG_Tiles:
    ; --- TILE 0: Vazio / Transparente (32 bytes zerados) ---
    .res 32, $00

    ; --- TILE 1: Bloco Sólido com Borda (Usa Cor 1 e Cor 2) ---
    ; Bitplanes 0 e 1 (Primeiros 16 bytes)
    .byte $FF, $00, $81, $7E, $81, $7E, $81, $7E
    .byte $81, $7E, $81, $7E, $81, $7E, $FF, $00
    ; Bitplanes 2 e 3 (Últimos 16 bytes - zerados pois usamos cores 1 a 3)
    .res 16, $00

    ; --- TILE 2: Faixa Central (Usa Cor 3) ---
    .byte $00, $00, $00, $00, $00, $00, $FF, $FF
    .byte $FF, $FF, $00, $00, $00, $00, $00, $00
    .res 16, $00



.segment "CODE"

.proc BuildTestBackgrounds
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda #$80
        sta VMAINC

        ; =====================================================================
        ; 1. PREENCHER BG1 (CHÃO) NAS DUAS TELAS ($4000 E $4400)
        ; =====================================================================
        ldx #$4000
        jsr @FillBG1Screen
        ldx #$4400
        jsr @FillBG1Screen

        ; =====================================================================
        ; 2. PREENCHER BG2 (PRÉDIOS) NAS DUAS TELAS ($4800 E $4C00)
        ; =====================================================================
        ldx #$4800
        jsr @FillBG2Screen
        ldx #$4C00
        jsr @FillBG2Screen

        plp
        rts

; --- Sub-rotina interna para preencher uma tela 32x32 do BG1 ---
@FillBG1Screen:
        stx VMADDL
        ; Linhas 0 a 19: Céu transparente (Tile 0)
        ldx #0
:       stz VMDATAL
        stz VMDATAH
        inx
        cpx #(32 * 20)
        bcc :-

        ; Linhas 20 a 22: Asfalto superior (Tile 1)
        ldx #0
:       lda #$01
        sta VMDATAL
        stz VMDATAH
        inx
        cpx #(32 * 3)
        bcc :-

        ; Linha 23: Faixa amarela central (Tile 2)
        ldx #0
:       lda #$02
        sta VMDATAL
        stz VMDATAH
        inx
        cpx #32
        bcc :-

        ; Linhas 24 a 27: Asfalto inferior (Tile 1)
        ldx #0
:       lda #$01
        sta VMDATAL
        stz VMDATAH
        inx
        cpx #(32 * 4)
        bcc :-
        rts

; --- Sub-rotina interna para preencher uma tela 32x32 do BG2 (com colunas alternadas) ---
@FillBG2Screen:
        stx VMADDL
        ; Linhas 0 a 9: Céu vazio
        ldx #0
:       stz VMDATAL
        stz VMDATAH
        inx
        cpx #(32 * 10)
        bcc :-

        ; Linhas 10 a 19: Prédios alternando bloco sólido e espaço para ver o movimento
        ldx #0
@BG2_Loop:
        txa
        and #$03                        ; A cada 4 tiles, deixa 1 coluna vazia (céu)
        cmp #$03
        beq @BG2_Vazio

        lda #$01                        ; Tile 1 (Bloco azul)
        sta VMDATAL
        lda #$04                        ; Paleta 1
        sta VMDATAH
        bra @BG2_Next

@BG2_Vazio:
        stz VMDATAL
        stz VMDATAH

@BG2_Next:
        inx
        cpx #(32 * 10)
        bcc @BG2_Loop
        rts
.endproc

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
        ; DJ 1 (Esquerda): Cabeça $80 em (Col 11, Row 4), Corpo $C0 em (Col 11, Row 8)
        lda #$80
        ldx #($4800 + (4 * 32) + 11)
        jsr DrawClub32x32Block

        lda #$C0
        ldx #($4800 + (8 * 32) + 11)
        jsr DrawClub32x32Block

        ; DJ 2 (Direita): Cabeça $84 em (Col 17, Row 4), Corpo $C4 em (Col 17, Row 8)
        lda #$84
        ldx #($4800 + (4 * 32) + 17)
        jsr DrawClub32x32Block

        lda #$C4
        ldx #($4800 + (8 * 32) + 17)
        jsr DrawClub32x32Block

        ; --- C. Mesa de DJ (64x64 = 8x8 tiles a partir do $06, espelhada no meio) ---
        jsr DrawClubDJTable

        ; --- D. Corpos dos VaderCrabs da Multidão (Metade esq $40 + espelho H-Flip) ---
        ldx #($4800 + (14 * 32) + 0)    ; Vader 1 (Col 0..3, Row 14..17)
        jsr DrawClubVaderBody
        ldx #($4800 + (15 * 32) + 4)    ; Vader 2 (Col 4..7, Row 15..18)
        jsr DrawClubVaderBody
        ldx #($4800 + (15 * 32) + 24)   ; Vader 3 (Col 24..27, Row 15..18)
        jsr DrawClubVaderBody
        ldx #($4800 + (14 * 32) + 28)   ; Vader 4 (Col 28..31, Row 14..17)
        jsr DrawClubVaderBody

        ; =====================================================================
        ;   6. DESENHA QUADRO INICIAL ANIMADO NO BG1 (VRAM $4000)
        ; =====================================================================
        ; Globo de Boate ($88) no topo central (Col 14..17, Row 1..4)
        lda #$88
        ldx #($4000 + (1 * 32) + 14)
        jsr DrawClub32x32Block

        ; Cabeças dos 4 VaderCrabs ($00) na posição normal (Row 10 / Row 11)
        lda #$00
        ldx #($4000 + (10 * 32) + 0)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 4)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (11 * 32) + 24)
        jsr DrawClub32x32Block
        lda #$00
        ldx #($4000 + (10 * 32) + 28)
        jsr DrawClub32x32Block

        ; Zera scroll de BG1 e BG2 para tela fixa
        stz BG1HOFS
        stz BG1HOFS
        stz BG2HOFS
        stz BG2HOFS

        plp
        rts
.endproc

; -----------------------------------------------------------------------------
;   DrawClub32x32Block: Desenha grade 4x4 de tiles a partir de A no endereço X
;   Entrada: A (8-bit) = Tile inicial | X (16-bit) = Endereço VRAM do canto sup-esq
; -----------------------------------------------------------------------------
.export DrawClub32x32Block
.proc DrawClub32x32Block
        .a8
        .i16
        sta z:DP_TEMP_00                ; Tile base da linha atual
        stx z:DP_TEMP_02                ; Endereço VRAM atual
        ldy #4                          ; 4 linhas (32px)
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

        lda z:DP_TEMP_00
        clc
        adc #2
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #3
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        ; Próxima linha na folha (+$10) e próxima linha no tilemap (+32)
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
;   DrawClubVaderBody: Desenha corpo 32x32 usando $40..$71 na esq e espelho na dir
;   Entrada: X (16-bit) = Endereço VRAM do canto sup-esq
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

        ; Coluna 0 e 1 (Normal)
        lda z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda #CLUB_PAL_NORM
        sta VMDATAH

        ; Coluna 2 e 3 (Espelho H-Flip: Col 1 espelhada, depois Col 0 espelhada)
        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH

        lda z:DP_TEMP_00
        sta VMDATAL
        lda #CLUB_PAL_HFLIP
        sta VMDATAH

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