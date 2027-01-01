; =============================================================================
; SkyMiniHero.s - Mini Hero (32x16) da Fase 3 (Banco ROM4)
; =============================================================================
.p816
.smart

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.INCLUDE "MemoryMapWRAM.inc"
.INCLUDE "SkyMiniHero.inc"

.INCLUDE "SkyArena.inc"

.include "Assets.inc"


.import BigHero
.import HUD_Dirty_Flag
.import Stage_Damage_Taken


.segment "BSS"
SkyHero_X:      .res 1
SkyHero_Y:      .res 1
SkyHero_Facing: .res 1                  ; 0 = Direita, 1 = Esquerda
SkyHero_Pose:   .res 1                  ; 0 = Normal ($00/$02), 1 = Freio ($04/$06), 2 = Mergulho ($08/$0A)


.segment "SKYDATA"
; Tiles base de cada pose (2 sprites 16x16 lado a lado: esquerda e direita)
SkyHero_Pose_Tiles_Right:
    .byte $00, $02                      ; Pose 0: Normal
    .byte $04, $06                      ; Pose 1: Freando (X)
    .byte $08, $0A                      ; Pose 2: Mergulho (A)

SkyHero_Pose_Tiles_Left:
    .byte $02, $00                      ; Pose 0: Normal (invertido para H-Flip)
    .byte $06, $04                      ; Pose 1: Freando (invertido para H-Flip)
    .byte $0A, $08                      ; Pose 2: Mergulho (invertido para H-Flip)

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
    stz SkyHero_Pose

    stz BigHero + BigHeroStruct::State
    stz BigHero + BigHeroStruct::HurtTimer
    lda BigHero + BigHeroStruct::Max_HP
    sta BigHero + BigHeroStruct::HP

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


    ; Decrementa timer de invulnerabilidade pos-dano
    lda BigHero + BigHeroStruct::HurtTimer
    beq @RecoverHeroY
    dec BigHero + BigHeroStruct::HurtTimer

@RecoverHeroY:
    lda SkyHero_Y
    cmp #SKY_HERO_START_Y
    bcs @CheckPoses
    inc SkyHero_Y
@CheckPoses:

    ; --- Define Pose de queda conforme botoes X (freio) e A (mergulho) ---
    rep #$20
    .a16
    lda JOYHELD1
    and #X_BUTTON
    sep #$20
    .a8
    beq @CheckDiveButton

    lda #SKY_HERO_POSE_BRAKE
    sta SkyHero_Pose
    bra @CheckHorizontalInput

@CheckDiveButton:
    rep #$20
    .a16
    lda JOYHELD1
    and #A_BUTTON
    sep #$20
    .a8
    beq @SetNormalPose

    lda #SKY_HERO_POSE_DIVE
    sta SkyHero_Pose
    bra @CheckHorizontalInput

@SetNormalPose:
    lda #SKY_HERO_POSE_NORMAL
    sta SkyHero_Pose

@CheckHorizontalInput:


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

        ; Pisca a cada frame enquanto estiver invulneravel (HurtTimer > 0)
    lda BigHero + BigHeroStruct::HurtTimer
    beq @DrawHeroSprites
    and #$01
    bne @DrawHeroSprites
    rts                                 ; Em frames pares do HurtTimer, oculta o sprite!

@DrawHeroSprites:


    ; Calcula indice base na tabela de tiles: Pose * 2
    lda SkyHero_Pose
    asl a
    sta z:DP_TEMP_00                    ; DP_TEMP_00 = Pose * 2

    ; Define atributo OAM ($30 = direita, $70 = esquerda com H-Flip)
    lda SkyHero_Facing
    beq @AttrRight
    lda #$70
    bra @StoreAttr
@AttrRight:
    lda #$30
@StoreAttr:
    sta z:DP_TEMP_01                    ; DP_TEMP_01 = Atributo OAM

    ; --- SPRITE 0 (Bloco Esquerdo 16x16: X + 0) ---
    lda SkyHero_X
    sta OAMMIRROR, x
    inx
    lda SkyHero_Y
    sta OAMMIRROR, x
    inx

    stx z:DP_TEMP_02
    lda z:DP_TEMP_00
    rep #$30
    .a16
    and #$00FF
    tax
    sep #$20
    .a8
    lda SkyHero_Facing
    bne @Tile0Left
    lda f:SkyHero_Pose_Tiles_Right, x
    bra @WriteTile0
@Tile0Left:
    lda f:SkyHero_Pose_Tiles_Left, x
@WriteTile0:
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx

    lda z:DP_TEMP_01
    sta OAMMIRROR, x
    inx

    ; --- SPRITE 1 (Bloco Direito 16x16: X + 16) ---
    lda SkyHero_X
    clc
    adc #16
    sta OAMMIRROR, x
    inx
    lda SkyHero_Y
    sta OAMMIRROR, x
    inx

    stx z:DP_TEMP_02
    lda z:DP_TEMP_00
    inc a                               ; Pose * 2 + 1
    rep #$30
    .a16
    and #$00FF
    tax
    sep #$20
    .a8
    lda SkyHero_Facing
    bne @Tile1Left
    lda f:SkyHero_Pose_Tiles_Right, x
    bra @WriteTile1
@Tile1Left:
    lda f:SkyHero_Pose_Tiles_Left, x
@WriteTile1:
    ldx z:DP_TEMP_02
    sta OAMMIRROR, x
    inx

    lda z:DP_TEMP_01
    sta OAMMIRROR, x
    inx

    rts
.endproc


; -----------------------------------------------------------------------------
; SkyMiniHero_TakeDamage (near - chamar via JSR dentro de SKYCODE)
; Aplica 1 de dano ao BigHero, ativa HurtTimer (45 frames) e recuo visual.
; -----------------------------------------------------------------------------
.proc SkyMiniHero_TakeDamage
    sep #$20
    rep #$10
    .a8
    .i16

    ; Ignora se ja esta invulneravel
    lda BigHero + BigHeroStruct::HurtTimer
    bne @Done

    rep #$20
    .a16
    inc Stage_Damage_Taken
    sep #$20
    .a8

    lda BigHero + BigHeroStruct::HP
    sec
    sbc #1
    bcs @SaveHP
    lda #0
@SaveHP:
    sta BigHero + BigHeroStruct::HP
    lda #1
    sta HUD_Dirty_Flag

    ; Ativa 45 frames de invulnerabilidade + recuo visual de 8px para cima
    lda #45
    sta BigHero + BigHeroStruct::HurtTimer
    lda SkyHero_Y
    sec
    sbc #8
    sta SkyHero_Y

    ; Se HP zerou, marca BigHero como morto
    lda BigHero + BigHeroStruct::HP
    bne @Done
    lda #STATE_DEAD
    sta BigHero + BigHeroStruct::State

@Done:
    rts
.endproc
