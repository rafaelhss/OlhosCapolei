; =============================================================================
; SkyMiniHero.s - Mini Hero (16x32) da Fase 3 (Banco ROM4)
; =============================================================================
.p816
.smart

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.INCLUDE "MemoryMapWRAM.inc"
.INCLUDE "SkyArena.inc"

.INCLUDE "SkyMiniHero.inc"

.export     SkyMiniHero_Draw
.export     SkyMiniHero_Update
.export     SkyMiniHero_Init

.segment "BSS"
SkyHero_X:      .res 1
SkyHero_Y:      .res 1
SkyHero_Facing: .res 1                  ; 0 = Direita, 1 = Esquerda

.segment "SKYDATA"
; Placeholder 32x16 (paraquedista horizontal):
; Direita  (Facing=0): bloco 0 em X+0,  bloco 1 em X+16
; Esquerda (Facing=1): bloco 0 em X+16, bloco 1 em X+0 (com H-Flip $40)
SkyHero_Layout_Right:
    .byte  0, 0, $00, $30               ; Esquerda 16x16
    .byte 16, 0, $02, $30               ; Direita  16x16

SkyHero_Layout_Left:
    .byte 16, 0, $00, $70               ; Direita  16x16 (H-Flip)
    .byte  0, 0, $02, $70               ; Esquerda 16x16 (H-Flip)


.segment "SKYCODE"

; -----------------------------------------------------------------------------
; SkyMiniHero_Init (near - chamar via JSR dentro de SKYCODE)
; -----------------------------------------------------------------------------
.proc SkyMiniHero_Init
    sep #$20
    rep #$10
    .a8
    .i16

    lda #SKY_HERO_START_X
    sta SkyHero_X
    lda #SKY_HERO_START_Y
    sta SkyHero_Y
    stz SkyHero_Facing

    rts
.endproc

; -----------------------------------------------------------------------------
; SkyMiniHero_Update (near - chamar via JSR dentro de SKYCODE)
; Move o Mini Hero apenas no eixo X entre SKY_HERO_MIN_X e SKY_HERO_MAX_X.
; -----------------------------------------------------------------------------
.proc SkyMiniHero_Update
    sep #$20
    rep #$10
    .a8
    .i16

    rep #$20
    .a16
    lda JOYHELD1
    and #RIGHT_BUTTON
    sep #$20
    .a8
    beq @CheckLeft

@MoveRight:
    stz SkyHero_Facing
    lda SkyHero_X
    clc
    adc #SKY_HERO_SPEED_X
    cmp #SKY_HERO_MAX_X
    bcc @SaveRightX
    lda #SKY_HERO_MAX_X
@SaveRightX:
    sta SkyHero_X
    rts

@CheckLeft:
    rep #$20
    .a16
    lda JOYHELD1
    and #LEFT_BUTTON
    sep #$20
    .a8
    beq @Done

@MoveLeft:
    lda #1
    sta SkyHero_Facing
    lda SkyHero_X
    sec
    sbc #SKY_HERO_SPEED_X
    cmp #SKY_HERO_MIN_X
    bcs @SaveLeftX
    lda #SKY_HERO_MIN_X
@SaveLeftX:
    sta SkyHero_X

@Done:
    rts
.endproc

; -----------------------------------------------------------------------------
; SkyMiniHero_Draw (near - chamar via JSR dentro de SKYCODE)
; Entrada/Saida: X = offset atual no OAMMIRROR (preservado e incrementado)
; -----------------------------------------------------------------------------
.proc SkyMiniHero_Draw
    sep #$20
    rep #$10
    .a8
    .i16

    stx z:DP_TEMP_02                    ; Salva ponteiro OAM atual
    ldy #$0000                          ; Y = indice na tabela (0..7)
@DrawLoop:
    ; Byte 0: Posicao X
    tyx
    lda SkyHero_Facing
    bne @ReadXLeft
    lda f:SkyHero_Layout_Right, x
    bra @AddHeroX
@ReadXLeft:
    lda f:SkyHero_Layout_Left, x
@AddHeroX:
    clc
    adc SkyHero_X
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx
    stx z:DP_TEMP_02
    iny

    ; Byte 1: Posicao Y
    tyx
    lda f:SkyHero_Layout_Right, x
    clc
    adc SkyHero_Y
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx
    stx z:DP_TEMP_02
    iny

    ; Byte 2: Tile ID
    tyx
    lda SkyHero_Facing
    bne @ReadTileLeft
    lda f:SkyHero_Layout_Right, x
    bra @WriteTile
@ReadTileLeft:
    lda f:SkyHero_Layout_Left, x
@WriteTile:
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx
    stx z:DP_TEMP_02
    iny

    ; Byte 3: Atributos
    tyx
    lda SkyHero_Facing
    bne @ReadAttrLeft
    lda f:SkyHero_Layout_Right, x
    bra @WriteAttr
@ReadAttrLeft:
    lda f:SkyHero_Layout_Left, x
@WriteAttr:
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx
    stx z:DP_TEMP_02
    iny

    cpy #8                              ; 2 blocos * 4 bytes = 8 bytes
    bcc @DrawLoop

    ldx z:DP_TEMP_02                    ; Retorna X atualizado
    rts
.endproc
