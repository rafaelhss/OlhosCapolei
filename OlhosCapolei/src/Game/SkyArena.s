; =============================================================================
; SkyArena.s - Fase 3: Queda Livre Vertical (Banco ROM4)
; =============================================================================
.p816
.smart

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.include "MemoryMapWRAM.inc"
.include "SkyArena.inc"

.segment "SKYDATA"
; Tiles 16-bit do BG1 (VRAM $4000, charbase $2000, Test_BG_Tiles $00..$02)
SKY_TILE_EMPTY      = $0000             ; Fundo vazio escuro (cor $00 da CGRAM)
SKY_TILE_WALL_SOLID = $0001             ; Bloco solido da parede (Paleta 0)
SKY_TILE_WALL_EDGE  = $0002             ; Borda interna do poco (Paleta 0)

.segment "SKYCODE"

; -----------------------------------------------------------------------------
; SkyArena_Init (far - chamar via JSL a partir de InitDemo em Forced Blank)
; -----------------------------------------------------------------------------
.proc SkyArena_Init
    php
    sep #$20
    rep #$10
    .a8
    .i16

    ; Cor $00 da CGRAM (fundo escuro da caverna)
    stz CGADD
    lda #$04
    sta CGDATA
    lda #$18
    sta CGDATA

    ; Configura BG1 (32x32 em $4000, tiles em $2000) e ativa BG1 + OBJ ($11)
    lda #$40
    sta BG1SC
    lda #$22
    sta BG12NBA
    lda #$11
    sta TM

    ; Preenche o mapa 32x32 do BG1 na VRAM ($4000) com as paredes da caverna
    jsr BuildSkyShaftTilemap

    ; Zera scrolls da PPU
    stz BG1HOFS
    stz BG1HOFS
    stz BG1VOFS
    stz BG1VOFS

    plp
    rtl
.endproc

; -----------------------------------------------------------------------------
; BuildSkyShaftTilemap (near - interno ao SKYCODE)
; Desenha 32x32 tiles em VRAM $4000 (colunas 0..4 e 27..31 = parede; 5..26 = vazio)
; -----------------------------------------------------------------------------
.proc BuildSkyShaftTilemap
    sep #$20
    rep #$10
    .a8
    .i16

    lda #$80
    sta VMAINC
    ldx #$4000
    stx VMADDL

    ldy #$0000
@TileLoop:
    tya
    and #$001F
    rep #$20
    .a16

    cmp #4
    bcc @LeftSolid
    beq @LeftEdge
    cmp #27
    bcc @CenterEmpty
    beq @RightEdge

@RightSolid:
    lda #SKY_TILE_WALL_SOLID
    bra @WriteTile

@LeftSolid:
    lda #SKY_TILE_WALL_SOLID
    bra @WriteTile

@LeftEdge:
    lda #SKY_TILE_WALL_EDGE
    bra @WriteTile

@RightEdge:
    lda #SKY_TILE_WALL_EDGE
    bra @WriteTile

@CenterEmpty:
    lda #SKY_TILE_EMPTY

@WriteTile:
    sta VMDATAL
    sep #$20
    .a8
    iny
    cpy #1024
    bcc @TileLoop

    rts
.endproc

; -----------------------------------------------------------------------------
; SkyArena_Update (far - chamar via JSL a partir de GameLoop)
; -----------------------------------------------------------------------------
.proc SkyArena_Update
    php
    sep #$20
    rep #$10
    .a8
    .i16

    ; Etapa 1: fundo estatico de teste

    plp
    rtl
.endproc

