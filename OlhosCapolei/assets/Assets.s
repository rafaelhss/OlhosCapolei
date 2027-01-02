; -----------------------------------------------------------------------------
;   File: Assets.s
;   Description: Creates a segment for all assets and exports symbols to make
;   them accessible to other parts of the project.
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     SkyData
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
.export BoateData, BoatePal, RobotsData,Altern8Data

;-------------------------------------------------------------------------------

.INCLUDE "Registers.inc"
.INCLUDE "PPU.inc"
.INCLUDE "GameConstants.inc"

.import Current_Stage




;----- Assset Data -------------------------------------------------------------

.segment "SKYDATA"
SkyData: .INCBIN "SkySprites.vra" ;Usar a mesma paleta do hero normal.


.segment "BOSSDATA" 
RobotsData: .INCBIN "Robots.vra"
Altern8Data: .INCBIN "Woofers.vra"



.segment "BGDATA"
BoateData: .INCBIN "club_bg2.chr"             ; Folha única 8 KB (256 tiles 4bpp)
BoatePal: .INCBIN "SpritesBig8c.pal"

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


        LDA Current_Stage
        cmp #STAGE_4
        bne @BuildOutdoorBG
        jsr BuildCaveTestBackgrounds
        plp
        rts

@BuildOutdoorBG:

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


; =============================================================================
; BuildCaveTestBackgrounds - Cenário de Caverna de Teste para Fase 4
; BG1 ($4000): Teto rochoso (linhas 0..2), estalactites e parede rochosa (linhas 12..15)
; BG2 ($4800): Pilares rochosos distantes em parallax (linhas 3..15)
; =============================================================================
.proc BuildCaveTestBackgrounds
        sep #$20
        rep #$10
        .a8
        .i16

        ; --- 1. PREENCHE BG1 ($4000 - TETO DE CAVERNA, ESTALACTITES E PAREDE) ---
        lda #$80
        sta VMAINC
        ldx #$4000
        stx VMADDL

        ldy #0
@BG1Loop:
        tya
        lsr
        lsr
        lsr
        lsr
        lsr
        and #$001F                      ; A = Linha (0..31)
        rep #$20
        .a16

        ; Linhas 0..2: Teto rochoso sólido da caverna
        cmp #3
        bcc @CaveStoneDark

        ; Linha 3: Borda irregular do teto
        cmp #3
        beq @CaveStoneEdge

        ; Linhas 4..6: Estalactites penduradas a cada 4 colunas
        cmp #7
        bcs @CheckCaveWall
        tya
        and #$0003
        cmp #1
        beq @CaveStoneEdge
        bra @CaveEmpty

@CheckCaveWall:
        ; Linhas 13..15: Parede rochosa baixa no horizonte (acima do chão 2.5D na linha 16)
        cmp #13
        beq @CaveStoneEdge
        cmp #14
        beq @CaveStoneDark
        cmp #15
        beq @CaveStoneDark
        bra @CaveEmpty

@CaveStoneDark:
        lda #$0401                      ; Tile $01 (Sólido) + Paleta 1 (Tom escuro/rochoso)
        bra @WriteBG1

@CaveStoneEdge:
        lda #$0402                      ; Tile $02 (Borda/Detalhe) + Paleta 1
        bra @WriteBG1

@CaveEmpty:
        lda #$0000                      ; Transparente (mostra BG2 e cor de fundo)

@WriteBG1:
        sta VMDATAL
        sep #$20
        .a8
        iny
        cpy #1024
        bcc @BG1Loop

        ; --- 2. PREENCHE BG2 ($4800 - PILARES DISTANTES DA CAVERNA EM PARALLAX) ---
        ldx #$4800
        stx VMADDL

        ldy #0
@BG2Loop:
        tya
        lsr
        lsr
        lsr
        lsr
        lsr
        and #$001F                      ; A = Linha (0..31)
        rep #$20
        .a16

        ; Pilares rochosos de fundo entre as linhas 3 e 15 (a cada 8 colunas)
        cmp #3
        bcc @BG2Empty
        cmp #16
        bcs @BG2Empty

        tya
        and #$0007
        cmp #3
        beq @BG2PillarEdge
        cmp #4
        beq @BG2PillarSolid
        bra @BG2Empty

@BG2PillarEdge:
        lda #$0C02                      ; Tile $02 + Paleta 3 (Fundo distante)
        bra @WriteBG2

@BG2PillarSolid:
        lda #$0C01                      ; Tile $01 + Paleta 3
        bra @WriteBG2

@BG2Empty:
        lda #$0000

@WriteBG2:
        sta VMDATAL
        sep #$20
        .a8
        iny
        cpy #1024
        bcc @BG2Loop

        rts
.endproc
