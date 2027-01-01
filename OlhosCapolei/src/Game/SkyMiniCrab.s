; =============================================================================
; SkyMiniCrab.s - MiniCrabs (3x 16x16) da Fase 3 (Banco ROM4)
; =============================================================================
.p816
.smart

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.include "MemoryMapWRAM.inc"
.include "SkyMiniCrab.inc"
.include "SkyMiniHero.inc"

; Atributos OAM1 (bit 0 = 0 para OAM1, prioridade 3 + paleta OBJ)
SKY_CRAB_BODY_ATTR   = $30
SKY_CRAB_HEAD_ATTR   = $30

.segment "BSS"
SkyCrab_Active:      .res SKY_MAX_CRABS ; 0 = livre, 1 = ativo
SkyCrab_X:           .res SKY_MAX_CRABS ; Posicao X (40..184)
SkyCrab_Y:           .res SKY_MAX_CRABS ; Posicao Y na tela (0..224)
SkyCrab_HeadTile:    .res SKY_MAX_CRABS ; Tile da cabeca ($4C, $4E, $8A, $E0)
SkyCrab_DirX:        .res SKY_MAX_CRABS ; 0 = Direita (+1), 1 = Esquerda (-1)
SkyCrab_AnimTick:    .res 1             ; Contador global de frames para vento/movimento
SkyCrab_SpawnTimer:  .res 1
SkyCrab_RNGSeed:     .res 2
SkyCrab_OAMPtr:      .res 2

.segment "SKYDATA"
SkyCrab_Head_Table:
    .byte $4C                           ; 0: RapaCrab
    .byte $4E                           ; 1: VaderCrab
    .byte $8A                           ; 2: DengueCrab
    .byte $E0                           ; 3: PennyCrab

; Trepidação sutil de vento no paraquedas (-1, 0, +1 px)
SkyCrab_WindJitter_Table:
    .byte 0, 1, 0, $FF, 0, 1, $FF, 0
                        ; 3: PennyCrab

.segment "SKYCODE"

; -----------------------------------------------------------------------------
; SkyMiniCrab_Init (near - chamar via JSR dentro de SKYCODE)
; -----------------------------------------------------------------------------
.proc SkyMiniCrab_Init
    sep #$20
    rep #$10
    .a8
    .i16

    ldx #$0000
@ClearLoop:
    stz SkyCrab_Active, x
    inx
    cpx #SKY_MAX_CRABS
    bcc @ClearLoop

    lda #5                              ; Primeiro inimigo aparece em 5 frames
    sta SkyCrab_SpawnTimer

    rep #$20
    .a16
    lda #$ACE1
    sta SkyCrab_RNGSeed
    sep #$20
    .a8

    rts
.endproc

; -----------------------------------------------------------------------------
; NextSkyRNG (near - interno ao SKYCODE)
; -----------------------------------------------------------------------------
.proc NextSkyRNG
    rep #$20
    .a16
    lda SkyCrab_RNGSeed
    lsr a
    bcc @NoTap
    eor #$B400
@NoTap:
    sta SkyCrab_RNGSeed
    sep #$20
    .a8
    rts
.endproc

; -----------------------------------------------------------------------------
; SkyMiniCrab_Update (near - chamar via JSR dentro de SKYCODE)
; -----------------------------------------------------------------------------
.proc SkyMiniCrab_Update
    sep #$20
    rep #$10
    .a8
    .i16


    JSR NextSkyRNG
    and #$01
    sta SkyCrab_DirX, x

    ; --- 1. Controle de Spawn ---
    lda SkyCrab_SpawnTimer
    beq @TrySpawn
    dec SkyCrab_SpawnTimer
    bra @MoveCrabs

@TrySpawn:
    lda #SKY_CRAB_SPAWN_RATE
    sta SkyCrab_SpawnTimer

    ldx #$0000
@FindFreeSlot:
    lda SkyCrab_Active, x
    beq @SpawnInSlot
    inx
    cpx #SKY_MAX_CRABS
    bcc @FindFreeSlot
    bra @MoveCrabs

@SpawnInSlot:
    lda #1
    sta SkyCrab_Active, x
    lda #SKY_CRAB_SPAWN_Y               ; Nasce em Y = 224 (base da tela)
    sta SkyCrab_Y, x

    ; Sorteia X dentro da area jogavel (48..175, dentro de 40..184)
    jsr NextSkyRNG
    and #$7F
    clc
    adc #(SKY_CRAB_MIN_X + 8)
    sta SkyCrab_X, x

    ; Sorteia uma das 4 cabecas ($4C, $4E, $8A, $E0)
    jsr NextSkyRNG
    and #$03
    stx z:DP_TEMP_00
    rep #$30
    .a16
    and #$00FF
    tax
    sep #$20
    .a8
    lda f:SkyCrab_Head_Table, x
    ldx z:DP_TEMP_00
    sta SkyCrab_HeadTile, x

    ; --- 2. Subida relativa a velocidade de queda do Mini Hero ---
    ; --- 2. Velocidade Relativa (V_hero - V_crab_constante) ---
@MoveCrabs:
    lda SkyHero_Pose
    cmp #SKY_HERO_POSE_BRAKE
    beq @RelativeBrake
    cmp #SKY_HERO_POSE_DIVE
    beq @RelativeDive

@RelativeNormal:
    lda #$FF                            ; V_hero(4) - V_crab(3) = +1 px subindo (delta Y = -1)
    bra @StoreDeltaY
@RelativeBrake:
    lda #$01                            ; V_hero(2) - V_crab(3) = -1 px descendo (delta Y = +1)
    bra @StoreDeltaY
@RelativeDive:
    lda #$FB                            ; V_hero(8) - V_crab(3) = +5 px subindo (delta Y = -5)
@StoreDeltaY:
    sta z:DP_TEMP_01                    ; Delta Y com sinal (-5, -1 ou +1)

    ldx #$0000
@MoveLoop:
    lda SkyCrab_Active, x
    beq @NextCrab

    lda SkyCrab_Y, x
    clc
    adc z:DP_TEMP_01
    sta SkyCrab_Y, x

    ; Nasce em Y=224. Se sair pelo topo (wrap -> 251..255) ou pela base (225..240), desativa!
    cmp #(SKY_CRAB_SPAWN_Y + 1)
    bcc @DriftHorizontal
    stz SkyCrab_Active, x
    bra @NextCrab

@DriftHorizontal:

    

    ; --- Deriva horizontal lenta (1px a cada 2 frames) ---
    LDA SkyCrab_AnimTick
    and #$01
    bne @NextCrab

    lda SkyCrab_DirX, x
    bne @DriftLeft

@DriftRight:
    lda SkyCrab_X, x
    inc a
    cmp #SKY_CRAB_MAX_X
    bcc @SaveDriftX
    lda #1
    sta SkyCrab_DirX, x                 ; Bateu na parede direita -> inverte para esquerda
    lda #SKY_CRAB_MAX_X
    bra @SaveDriftX

@DriftLeft:
    lda SkyCrab_X, x
    dec a
    cmp #SKY_CRAB_MIN_X
    bcs @SaveDriftX
    stz SkyCrab_DirX, x                 ; Bateu na parede esquerda -> inverte para direita
    lda #SKY_CRAB_MIN_X

@SaveDriftX:
    sta SkyCrab_X, x



    ; Nasce em 224 e sobe ate 0. Ao cruzar 0, faz wrap para >= 225 e desativa.
    cmp #(SKY_CRAB_SPAWN_Y + 1)
    bcc @NextCrab
    stz SkyCrab_Active, x

@NextCrab:
    inx
    cpx #SKY_MAX_CRABS
    bcc @MoveLoop

    rts
.endproc
; -----------------------------------------------------------------------------
; SkyMiniCrab_Draw (near - chamar via JSR dentro de SKYCODE)
; Entrada/Saida: X = offset atual no OAMMIRROR (preservado e incrementado)
; -----------------------------------------------------------------------------
.proc SkyMiniCrab_Draw
    sep #$20
    rep #$10
    .a8
    .i16

    stx SkyCrab_OAMPtr                  ; Salva ponteiro OAM recebido em X
    ldy #$0000                          ; Y = indice do inimigo (0..3)

@DrawLoop:
    tyx
    lda SkyCrab_Active, x
    bne @RenderCrab
    jmp @NextCrab

@RenderCrab:
    lda SkyCrab_X, x
    sta z:DP_TEMP_00                    ; X base do MiniCrab
    lda SkyCrab_Y, x
    STA z:DP_TEMP_01                    ; Y base do MiniCrab
    


    
    lda SkyCrab_HeadTile, x
    sta z:DP_TEMP_03                    ; Tile da cabeca

    ldx SkyCrab_OAMPtr                  ; Recupera ponteiro OAM

    ; --- SPRITE 0: CABECA (X + 8, Y + 3, prioridade na frente do corpo) ---
    lda z:DP_TEMP_00
    clc
    adc #8
    sta OAMMIRROR, x
    inx
    lda z:DP_TEMP_01
    clc
    adc #6
    sta OAMMIRROR, x
    inx
    lda z:DP_TEMP_03
    sta OAMMIRROR, x
    inx
    lda #SKY_CRAB_HEAD_ATTR
    sta OAMMIRROR, x
    inx

    ; --- SPRITE 1: CORPO ESQUERDO (X + 0, Y + 0, Tile $6C) ---
    lda z:DP_TEMP_00
    sta OAMMIRROR, x
    inx
    lda z:DP_TEMP_01
    sta OAMMIRROR, x
    inx
    lda #$6C
    sta OAMMIRROR, x
    inx
    lda #SKY_CRAB_BODY_ATTR
    sta OAMMIRROR, x
    inx

    ; --- SPRITE 2: CORPO DIREITO (X + 16, Y + 0, Tile $6E) ---
    lda z:DP_TEMP_00
    clc
    adc #16
    sta OAMMIRROR, x
    inx
    lda z:DP_TEMP_01
    sta OAMMIRROR, x
    inx
    lda #$6E
    sta OAMMIRROR, x
    inx
    lda #SKY_CRAB_BODY_ATTR
    sta OAMMIRROR, x
    inx

    stx SkyCrab_OAMPtr                  ; Salva ponteiro OAM atualizado

@NextCrab:
    iny
    cpy #SKY_MAX_CRABS
    bcs @Done
    jmp @DrawLoop

@Done:
    ldx SkyCrab_OAMPtr                  ; Retorna X atualizado para o proximo modulo
    rts
.endproc
