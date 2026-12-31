; =============================================================================
; SkyArena.s - Fase 3: Queda Livre Vertical (Banco ROM4)
; =============================================================================
.p816
.smart

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.INCLUDE "MemoryMapWRAM.inc"
.INCLUDE "SkyArena.inc"
.INCLUDE "Assets.inc"

.import SkyData

.import     SkyMiniHero_Draw
.import     SkyMiniHero_Update
.import     SkyMiniHero_Init

.import ClearOAMHighTable


.segment "SKYDATA"
; Tiles 16-bit do BG1/BG2 (VRAM $4000 / $4800, charbase $2000)
SKY_TILE_EMPTY      = $0000             ; Fundo transparente/vazio
SKY_TILE_WALL_SOLID = $0001             ; Bloco solido da parede (BG1)
SKY_TILE_WALL_EDGE  = $0002             ; Borda interna do poco (BG1)
SKY_TILE_BG2_BLOCK  = $0002             ; Quadradinho de referencia parallax (BG2)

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

    ; Configura BG1 ($4000) e BG2 ($4800) 32x32, tiles em $2000, ativa BG1+BG2+OBJ ($13)
    lda #$40
    sta BG1SC
    lda #$48
    sta BG2SC
    lda #$22
    sta BG12NBA
    lda #$13
    sta TM

    ; Preenche BG1 (paredes do poco) e BG2 (quadradinhos de parallax)
    jsr BuildSkyShaftTilemap
    jsr BuildSkyBG2ParallaxMap

    ; Zera scrolls da PPU (BG1 e BG2)
    stz BG1HOFS
    stz BG1HOFS
    stz BG1VOFS
    stz BG1VOFS
    stz BG2HOFS
    stz BG2HOFS
    stz BG2VOFS
    stz BG2VOFS

    jsr LoadSkySpritesVRAM
    JSR SkyMiniHero_Init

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
; BuildSkyBG2ParallaxMap (near - interno ao SKYCODE)
; Desenha quadradinhos esparsos em VRAM $4800 para referencia visual de parallax
; -----------------------------------------------------------------------------
.proc BuildSkyBG2ParallaxMap
    sep #$20
    rep #$10
    .a8
    .i16

    lda #$80
    sta VMAINC
    ldx #$4800
    stx VMADDL

    ldy #$0000
@Loop:
    tya
    and #$0003                          ; Coluna mod 4 == 2?
    cmp #$0002
    bne @Empty

    tya
    and #$0060                          ; Linha mod 4 == 2? (bits 5..6)
    cmp #$0040
    bne @Empty

    rep #$20
    .a16
    lda #SKY_TILE_BG2_BLOCK
    bra @Write

@Empty:
    rep #$20
    .a16
    lda #SKY_TILE_EMPTY

@Write:
    sta VMDATAL
    sep #$20
    .a8
    iny
    cpy #1024
    bcc @Loop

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

    jsr SkyMiniHero_Update

    jsr ClearSkyOAMHighTable
    ldx #$0000
    jsr SkyMiniHero_Draw
    jsr HideSkyUnusedOAMSlots

    plp
    rtl
.endproc

; -----------------------------------------------------------------------------
; ClearSkyOAMHighTable (near - interno ao SKYCODE)
; Zera os 32 bytes da tabela alta da OAM (OAMMIRROR + 512)
; -----------------------------------------------------------------------------
.proc ClearSkyOAMHighTable
    sep #$20
    rep #$10
    .a8
    .i16

    ldx #$0000
@Loop:
    stz OAMMIRROR + 512, x
    inx
    cpx #32
    bcc @Loop

    rts
.endproc



; -----------------------------------------------------------------------------
; HideSkyUnusedOAMSlots (near - interno ao SKYCODE)
; Entrada: X = offset atual no OAMMIRROR (multiplo de 4, ate 512)
; Coloca Y = $F0 (fora da tela) em todos os slots OAM restantes.
; -----------------------------------------------------------------------------
.proc HideSkyUnusedOAMSlots
    sep #$20
    rep #$10
    .a8
    .i16

    lda #$F0
@Loop:
    cpx #512
    bcs @Done
    sta OAMMIRROR + 1, x
    inx
    inx
    inx
    inx
    bra @Loop
@Done:
    rts
.endproc

; -----------------------------------------------------------------------------
; LoadSkySpritesVRAM (near - interno ao SKYCODE)
; Carrega SkyData (8 KB = $2000 bytes) para VRAM $0000 (pagina 00 de OBJ) via DMA0
; -----------------------------------------------------------------------------
.proc LoadSkySpritesVRAM
    sep #$20
    rep #$10
    .a8
    .i16

    lda #$80
    sta VMAINC
    ldx #$0000
    stx VMADDL

    lda #$01
    sta DMAP0
    lda #$18                            ; $2118 = VMDATAL
    sta BBAD0

    ldx #.loword(SkyData)
    stx A1T0L
    lda #^SkyData
    sta A1T0B

    ldx #$2000                          ; 1 pagina OBJ = 8192 bytes ($2000)
    stx DAS0L

    lda #$01
    sta MDMAEN

    rts
.endproc
