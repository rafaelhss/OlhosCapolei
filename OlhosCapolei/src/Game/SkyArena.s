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
.INCLUDE "SkyMiniHero.inc"
.include "SkyMiniCrab.inc"

.import SkyData

.import     SkyMiniHero_Draw
.import     SkyMiniHero_Update
.import     SkyMiniHero_Init
.import Game_State

.import ClearOAMHighTable, SkyMiniCrab_CheckHeroCollision, SkyMiniCrab_UpdateGameOver
.import BigHero
.import Go_Quote_Mode, Go_Sign_Timer, Go_Sign_Dirty





.segment "BSS"
Sky_State:          .res 1              ; 0 = Falling, 1 = Landing, 2 = Complete
Sky_Timer:          .res 2              ; Contador regressivo de 3600 frames
Sky_Landing_Timer:  .res 1              ; Pausa apos tocar o chao
Sky_BG1_Scroll_Y:   .res 2              ; Scroll vertical do BG1 (paredes)
Sky_BG2_Scroll_Y:   .res 2              ; Scroll vertical do BG2 (parallax)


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
    lda #$17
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
    JSR SkyMiniCrab_Init



    stz Sky_State
    stz Sky_Landing_Timer
    rep #$20
    .a16
    lda #SKY_STAGE_FRAMES
    sta Sky_Timer
    stz Sky_BG1_Scroll_Y
    stz Sky_BG2_Scroll_Y
    sep #$20
    .a8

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
; -----------------------------------------------------------------------------
; SkyArena_Update (far - chamar via JSL a partir de GameLoop)
; -----------------------------------------------------------------------------
.proc SkyArena_Update
    php
    sep #$20
    rep #$10
    .a8
    .i16

    lda Sky_State
    cmp #SKY_STATE_FALLING
    bne @CheckLanding

    jsr UpdateSkyFalling
    bra @RenderFrame

@CheckLanding:
    cmp #SKY_STATE_LANDING
    bne @RenderFrame

    jsr UpdateSkyLanding

@RenderFrame:
    jsr ClearSkyOAMHighTable
    ldx #$0000
    JSR SkyMiniHero_Draw
    JSR SkyMiniCrab_Draw
    jsr HideSkyUnusedOAMSlots

    plp
    rtl
.endproc

; -----------------------------------------------------------------------------
; UpdateSkyFalling (near - interno ao SKYCODE)
; Controla queda livre, scroll vertical BG1/BG2 e timer de 1 minuto (3600 frames)
; -----------------------------------------------------------------------------
.proc UpdateSkyFalling
    sep #$20
    rep #$10
    .a8
    .i16

    ; Atualiza movimento horizontal e pose (Normal / X / A) do Mini Hero
    jsr SkyMiniHero_Update
    JSR SkyMiniCrab_Update
    jsr SkyMiniCrab_CheckHeroCollision

    ; Se o HP do heroi zerou durante a queda, encerra a arena para Game Over
    lda BigHero + BigHeroStruct::State
    cmp #STATE_DEAD
    bne @ContinueFalling
    rts

@ContinueFalling:


    ; Seleciona velocidades de scroll conforme a pose ativa
    lda SkyHero_Pose
    cmp #SKY_HERO_POSE_BRAKE
    beq @SpeedBrake
    cmp #SKY_HERO_POSE_DIVE
    beq @SpeedDive

@SpeedNormal:
    ldx #SKY_SCROLL_BG1_NORMAL
    ldy #SKY_SCROLL_BG2_NORMAL
    bra @ApplyScroll

@SpeedBrake:
    ldx #SKY_SCROLL_BG1_BRAKE
    ldy #SKY_SCROLL_BG2_BRAKE
    bra @ApplyScroll

@SpeedDive:
    ldx #SKY_SCROLL_BG1_DIVE
    ldy #SKY_SCROLL_BG2_DIVE

@ApplyScroll:
    ; Incrementa Sky_BG1_Scroll_Y e Sky_BG2_Scroll_Y (em 16-bit para wrap suave)
    rep #$20
    .a16
    txa
    clc
    adc Sky_BG1_Scroll_Y
    sta Sky_BG1_Scroll_Y

    tya
    clc
    adc Sky_BG2_Scroll_Y
    sta Sky_BG2_Scroll_Y

    ; Decrementa timer de 3600 frames
;     lda Sky_Timer
;     beq @StartLanding
;     dec a
;     sta Sky_Timer
;     BNE @Done
    

    ; Subtrai a distancia percorrida neste frame (X = 2, 4 ou 8) da profundidade restante
    stx z:DP_TEMP_00
    lda Sky_Timer
    sec
    sbc z:DP_TEMP_00
    bcc @StartLanding                   ; Se deu underflow (< 0), chegou no fundo!
    beq @StartLanding                   ; Se chegou exatamente a 0, chegou no fundo!
    sta Sky_Timer
    bra @Done


@StartLanding:
    sep #$20
    .a8
    lda #SKY_STATE_LANDING
    sta Sky_State
    lda #SKY_HERO_POSE_BRAKE            ; Abre postura de freio/pouso
    sta SkyHero_Pose
    lda #SKY_LANDING_WAIT
    sta Sky_Landing_Timer

@Done:
    sep #$20
    .a8
    rts
.endproc

; -----------------------------------------------------------------------------
; UpdateSkyLanding (near - interno ao SKYCODE)
; Desce o Mini Hero ate SKY_HERO_LAND_Y (176) e encerra a fase apos a pausa.
; -----------------------------------------------------------------------------
.proc UpdateSkyLanding
    sep #$20
    rep #$10
    .a8
    .i16

    lda SkyHero_Y
    cmp #SKY_HERO_LAND_Y
    bcs @WaitOnGround

    clc
    adc #SKY_LANDING_SPEED_Y
    cmp #SKY_HERO_LAND_Y
    bcc @SaveHeroY
    lda #SKY_HERO_LAND_Y
@SaveHeroY:
    sta SkyHero_Y
    rts

@WaitOnGround:
    lda Sky_Landing_Timer
    beq @FinishStage
    dec Sky_Landing_Timer
    rts

@FinishStage:
    lda #SKY_STATE_COMPLETE
    sta Sky_State

    ; Dispara a tela de sumario (mesmo fluxo do BossVictory)
    lda #7
    sta Go_Quote_Mode
    lda #$FF
    sta Go_Sign_Timer
    lda #1
    sta Go_Sign_Dirty

    lda #GAME_STATE_BOSS_VICTORY
    sta Game_State
    rts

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

    ldx #$4000                         
    stx DAS0L

    lda #$01
    sta MDMAEN

    rts
.endproc

; -----------------------------------------------------------------------------
; SkyArena_UpdateGameOver (far - chamar via JSL a partir de UpdateGameOverState)
; Entrada/Saida: X = ponteiro OAMMIRROR atualizado para HideUnusedOAMSlots
; -----------------------------------------------------------------------------
.proc SkyArena_UpdateGameOver
    php
    sep #$20
    rep #$10
    .a8
    .i16

    jsr SkyMiniCrab_UpdateGameOver

    ldx #$0000
    jsr SkyMiniCrab_Draw

    plp
    rtl
.endproc
