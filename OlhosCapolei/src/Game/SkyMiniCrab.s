; =============================================================================
; SkyMiniCrab.s - MiniCrabs (3x 16x16) da Fase 3 (Banco ROM4)
; =============================================================================
.p816
.smart

.export SkyMiniCrab_CheckHeroCollision, SkyMiniCrab_UpdateGameOver

.include "Registers.inc"
.include "GameConstants.inc"
.include "DirectPage.inc"
.include "MemoryMapWRAM.inc"
.include "SkyMiniCrab.inc"
.include "SkyMiniHero.inc"

.import BigHero

; Atributos OAM1 (bit 0 = 0 para OAM1, prioridade 3 + paleta OBJ)
SKY_CRAB_BODY_ATTR   = $30
SKY_CRAB_HEAD_ATTR   = $30

.segment "BSS"
SkyCrab_Active:      .res SKY_MAX_CRABS ; 0 = livre, 1 = ativo
SkyCrab_X:           .res SKY_MAX_CRABS ; Posicao X (40..184)
SkyCrab_Y:           .res SKY_MAX_CRABS ; Byte baixo de Y relativo ao heroi
SkyCrab_Y_Hi:        .res SKY_MAX_CRABS ; Byte alto com sinal ($00 = tela, $FF = acima)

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

    ; --- 1. Controle de Spawn baseado na distancia percorrida ---
    lda SkyHero_Pose
    cmp #SKY_HERO_POSE_BRAKE
    beq @StepBrake
    cmp #SKY_HERO_POSE_DIVE
    beq @StepDive
    lda #4                              ; Normal: avanca 4 unidades por frame
    bra @SubSpawnTimer
@StepBrake:
    lda #2                              ; Freio: avanca 2 unidades por frame
    bra @SubSpawnTimer
@StepDive:
    lda #8                              ; Mergulho: avanca 8 unidades por frame

@SubSpawnTimer:
    sta z:DP_TEMP_00
    lda SkyCrab_SpawnTimer
    sec
    sbc z:DP_TEMP_00
    bcc @TriggerSpawn
    beq @TriggerSpawn
    sta SkyCrab_SpawnTimer
    bra @MoveCrabs

@TriggerSpawn:
    lda #180                            ; Intervalo de distancia (180 / 4 = 45 frames no normal, 22 frames no A)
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

    ; Se estiver freando (X), inimigo vem de CIMA (-16 = $FFF0); senao vem de BAIXO (224 = $00E0)
    lda SkyHero_Pose
    cmp #SKY_HERO_POSE_BRAKE
    beq @SpawnAtTop

@SpawnAtBottom:
    lda #SKY_CRAB_SPAWN_Y               ; $E0 (224)
    sta SkyCrab_Y, x
    stz SkyCrab_Y_Hi, x                 ; $00
    bra @PickSpawnX

@SpawnAtTop:
    lda #$F0                            ; -16 ($FFF0)
    sta SkyCrab_Y, x
    lda #$FF
    sta SkyCrab_Y_Hi, x

@PickSpawnX:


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
    ldy #$FFFF                          ; -1 px (sobe 1px/frame)
    bra @StoreDeltaY
@RelativeBrake:
    ldy #$0001                          ; +1 px (desce 1px/frame)
    bra @StoreDeltaY
@RelativeDive:
    ldy #$FFFB                          ; -5 px (sobe 5px/frame)
@StoreDeltaY:
    sty z:DP_TEMP_01                    ; DP_TEMP_01..02 = Delta Y 16-bit com sinal

    ldx #$0000
@MoveLoop:
    lda SkyCrab_Active, x
    beq @NextCrab

    ; Soma 16-bit: Y_16 = Y_16 + DeltaY_16
    lda SkyCrab_Y, x
    clc
    adc z:DP_TEMP_01
    sta SkyCrab_Y, x
    lda SkyCrab_Y_Hi, x
    adc z:DP_TEMP_02
    sta SkyCrab_Y_Hi, x

    ; Verifica limites: se Hi == $00, desativa se Lo >= 225 (saiu por baixo)
    bne @CheckTopLimit
    lda SkyCrab_Y, x
    cmp #(SKY_CRAB_SPAWN_Y + 1)
    bcc @DriftHorizontal
    stz SkyCrab_Active, x
    bra @NextCrab

@CheckTopLimit:
    ; Se Hi == $FF (acima da tela), mantem vivo ate Y < -120 (Lo < $88)
    cmp #$FF
    bne @DeactivateTop
    lda SkyCrab_Y, x
    cmp #$88                            ; Margem de 120px acima da borda superior
    bcs @DriftHorizontal

@DeactivateTop:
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
    bne @CheckVisibleY
    jmp @NextCrab

@CheckVisibleY:
    lda SkyCrab_Y_Hi, x
    beq @RenderCrab                     ; Hi == $00 (dentro da tela 0..224): desenha!
    cmp #$FF
    bne @SkipDraw                       ; Hi diferente de $00 e $FF: fora da tela
    lda SkyCrab_Y, x
    cmp #240                            ; Entre -16 e -1 px (240..255): ainda visivel no topo!
    bcs @RenderCrab

@SkipDraw:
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


; -----------------------------------------------------------------------------
; SkyMiniCrab_CheckHeroCollision (near - chamar via JSR dentro de SKYCODE)
; Testa colisao AABB do Mini Hero (32x16) contra todos os MiniCrabs ativos.
; Qualquer toque (em qualquer pose) aplica dano via SkyMiniHero_TakeDamage.

; • Como SkyMiniHero.s, SkyMiniCrab.s e SkyArena.s estão no banco ROM4 (SKYCODE), e ApplyGenericHeroHit / PlaySFX / DrawHUDPortraits / UpdateBG3HUD estão no banco ROM0 (CODE), não podemos chamar JSR ApplyGenericHeroHit nem jsr PlaySFX direto do ROM4 (pois são rotinas near que terminam com RTS no ROM0).
; • Em vez disso, fazemos toda a verificação de colisão e desconto de HP diretamente no ROM4 (onde BigHero em WRAM $7E:xxxx é acessível diretamente!) e, se quiser mostrar o HUD do BG3 na Fase 3 (barra de vida do herói!), é só ativar o BG3 no TM ($17 = BG1+BG2+BG3+OBJ) e chamar DrawHUDPortraits no Main.s se quiser — ou manter o HUD limpo e apenas atualizar BigHero + BigHeroStruct::HP, HurtTimer (com piscada visual no SkyMiniHero_Draw), Stage_Damage_Taken e transição para Game Over quando HP == 0!
; -----------------------------------------------------------------------------
.proc SkyMiniCrab_CheckHeroCollision
    sep #$20
    rep #$10
    .a8
    .i16

    ; Se heroi ja esta invulneravel ou morto, sai rapido
    lda BigHero + BigHeroStruct::HurtTimer
    bne @Exit
    lda BigHero + BigHeroStruct::State
    cmp #STATE_DEAD
    beq @Exit

    ; Calcula AABB do Mini Hero com margem justa de 2px:
    ; DP_TEMP_00 = Hero_X1, DP_TEMP_01 = Hero_X2
    ; DP_TEMP_02 = Hero_Y1, DP_TEMP_03 = Hero_Y2
    lda SkyHero_X
    clc
    adc #2
    sta z:DP_TEMP_00
    lda SkyHero_X
    clc
    adc #(SKY_HERO_WIDTH - 2)           ; +30
    sta z:DP_TEMP_01

    lda SkyHero_Y
    clc
    adc #2
    sta z:DP_TEMP_02
    lda SkyHero_Y
    clc
    adc #(SKY_HERO_HEIGHT - 2)          ; +14
    sta z:DP_TEMP_03

    ldx #$0000
@CheckLoop:
    lda SkyCrab_Active, x
    beq @NextCrab

    ; Ignora se estiver fora da janela visivel (Y_Hi != 0)
    lda SkyCrab_Y_Hi, x
    bne @NextCrab

    ; --- Eixo X: Hero_X2 > Crab_X1 && Hero_X1 < Crab_X2 ---
    lda SkyCrab_X, x
    clc
    adc #2                              ; Crab_X1
    cmp z:DP_TEMP_01                    ; Crab_X1 >= Hero_X2?
    bcs @NextCrab

    lda SkyCrab_X, x
    clc
    adc #(SKY_CRAB_WIDTH - 2)           ; Crab_X2 (+30)
    cmp z:DP_TEMP_00                    ; Crab_X2 <= Hero_X1?
    bcc @NextCrab
    beq @NextCrab

    ; --- Eixo Y: Hero_Y2 > Crab_Y1 && Hero_Y1 < Crab_Y2 ---
    lda SkyCrab_Y, x
    clc
    adc #2                              ; Crab_Y1
    cmp z:DP_TEMP_03                    ; Crab_Y1 >= Hero_Y2?
    bcs @NextCrab

    lda SkyCrab_Y, x
    clc
    adc #(SKY_CRAB_HEIGHT - 2)          ; Crab_Y2 (+17)
    cmp z:DP_TEMP_02                    ; Crab_Y2 <= Hero_Y1?
    bcc @NextCrab
    beq @NextCrab

    ; --- COLISAO CONFIRMADA! ---
    jsr SkyMiniHero_TakeDamage
    rts                                 ; Ja tomou hit neste frame, encerra loop

@NextCrab:
    inx
    cpx #SKY_MAX_CRABS
    bcc @CheckLoop

@Exit:
    rts
.endproc

; -----------------------------------------------------------------------------
; SkyMiniCrab_UpdateGameOver (near - chamar via JSR dentro de SKYCODE)
; Faz os MiniCrabs remanescentes cairem para baixo (+3 px/frame) ate sumirem.
; -----------------------------------------------------------------------------
.proc SkyMiniCrab_UpdateGameOver
    sep #$20
    rep #$10
    .a8
    .i16

    ldx #$0000
@Loop:
    lda SkyCrab_Active, x
    beq @Next

    ; Soma +3 (16-bit com sinal) na posicao Y do caranguejo
    lda SkyCrab_Y, x
    clc
    adc #3
    sta SkyCrab_Y, x
    lda SkyCrab_Y_Hi, x
    adc #$00
    sta SkyCrab_Y_Hi, x

    ; Se Hi == $00 e Lo >= 225 (saiu pela base da tela), desativa
    bne @Next
    lda SkyCrab_Y, x
    cmp #(SKY_CRAB_SPAWN_Y + 1)
    bcc @Next
    stz SkyCrab_Active, x

@Next:
    inx
    cpx #SKY_MAX_CRABS
    bcc @Loop

    rts
.endproc
