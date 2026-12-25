.p816
.a8
.i16

.include "Audio.inc"
.include "DirectPage.inc"

.import spcBoot
.import spcSetBank
.import spcLoad
.import spcPlay
.import spcStop
.import spcSetModuleVolume
.import spcLoadEffect
.import spcEffect
.import spcFxParams
.import spcGlobalVolume
.import spcProcess
.import spcFlush

.import SOUNDBANK_DATA
.import Camera_X

SFX_DEFAULT_PITCH  = 36     ; C5 (16000 Hz original do OpenMPT)
SFX_DEFAULT_VOLUME = 15     ; Volume maximo do canal SFX (0-15)

.segment "BSS"
Audio_Initialized: .res 1
SFX_Channel_Next:  .res 1
SFX_Pan_Temp:      .res 1
SFX_Pitch_Index:   .res 1


.segment "RODATA"
SFX_Pitch_Table:
    .byte 36, 37, 35, 38, 36, 34, 37, 35


; ----------------------------------------------------------------------------
; InitAudio (Blindado para Hardware Real SNES + Flashcarts)
; ----------------------------------------------------------------------------
.proc InitAudio
    php
    phb
    phd
    sep #$20
    rep #$10
    .a8
    .i16

    pea $0000
    pld                     ; Garante Direct Page (D) = $0000

    lda #$00
    pha
    plb                     ; Garante DBR = $00 para portas $2140-$2143

    lda Audio_Initialized
    bne @AlreadyInitialized

    ; 1. Envia o driver SNESMOD para a ARAM via protocolo IPL
    jsr spcBoot

    lda #^SOUNDBANK_DATA
    jsr spcSetBank

    ; 2. Carrega modulo 0 para inicializar DIR e DSP no SPC700 real
    ldx #0
    jsr spcLoad

    ldx #$1000
@WaitAfterLoad:
    dex
    bne @WaitAfterLoad

    ; 3. Carrega os 6 SFX reais (indices 1..6 a partir de SB_SRCTABLE $8184)
    ldx #1                  ; $84D0 -> SFX_WATER_SHOT (ID 0)
    jsr spcLoadEffect
    ldx #2                  ; $8EAC -> SFX_TOING (ID 1)
    jsr spcLoadEffect
    ldx #3                  ; $9CC0 -> SFX_STONE_HIT (ID 2)
    jsr spcLoadEffect
    ldx #4                  ; $A58E -> SFX_WOOD_HIT (ID 3)
    jsr spcLoadEffect
    ldx #5                  ; $ABE6 -> SFX_IRON_HIT (ID 4)
    jsr spcLoadEffect
    ldx #6                  ; $B838 -> SFX_LIGHTSABER_SWOOSH (ID 5)
    jsr spcLoadEffect

    ldx #$2000
@WaitAfterSFX:
    dex
    bne @WaitAfterSFX

    ; 4. Destrava MVOL no S-DSP real iniciando Pattern 0 e parando em seguida
    lda #0
    jsr spcSetModuleVolume
    lda #0
    jsr spcPlay
    jsr spcFlush

    ldx #$FFFF
@WaitDSPReady:
    dex
    bne @WaitDSPReady

    jsr spcStop
    jsr spcFlush

    ; 5. Aplica volume global maximo (0-127)
    lda #127
    jsr spcGlobalVolume
    jsr spcFlush

    stz SFX_Channel_Next
    stz SFX_Channel_Next
    stz SFX_Pitch_Index

    lda #1
    sta Audio_Initialized

@AlreadyInitialized:

    pld
    plb
    plp
    rts
.endproc
; ----------------------------------------------------------------------------
; PlaySFX (Toca no centro fixo: Pan = 7, ideal para menus e eventos globais)
; Entrada: A (8-bit) = ID do SFX (0 a 5)
; ----------------------------------------------------------------------------
.proc PlaySFX
    php
    sep #$20
    .a8

    pha
    lda #120                ; 120 / 16 = 7 (Centro exato)
    sta SFX_Pan_Temp
    pla

    jsr PlaySFXCore

    plp
    rts
.endproc

; ----------------------------------------------------------------------------
; PlaySFXAtX (Converte DP_HERO_CENTER_X do mundo para tela 0..255 -> Pan 0..15)
; Entrada: A (8-bit) = ID do SFX (0 a 5)
; ----------------------------------------------------------------------------
.proc PlaySFXAtX
    php
    phb
    phd
    sep #$20
    .a8

    pea $0000
    pld                     ; Garante D = $0000

    pha                     ; Salva SFX ID na pilha
    lda #$00
    pha
    plb                     ; Garante DBR = $00 para ler Camera_X

    ; Converte posicao do mundo (16-bit) para posicao relativa a tela (0..255)
    rep #$20
    .a16
    lda z:DP_HERO_CENTER_X
    sec
    sbc Camera_X
    bpl @CheckUpperBound
    lda #$0000              ; Clamp minimo = 0 (100% Esquerda)
    bra @StoreScreenX

@CheckUpperBound:
    cmp #$0100
    bcc @StoreScreenX
    lda #$00FF              ; Clamp maximo = 255 (100% Direita)

@StoreScreenX:
    sep #$20
    .a8
    sta SFX_Pan_Temp        ; Salva byte baixo (0..255)

    plb
    pla                     ; Recupera SFX ID

    jsr PlaySFXCore

    pld
    plp
    rts
.endproc

; ----------------------------------------------------------------------------
; PlaySFXCore (Nucleo interno: converte SFX_Pan_Temp 0..255 -> Pan 0..15)
; ----------------------------------------------------------------------------
.proc PlaySFXCore
    php
    phb
    phx
    phy
    phd

    sep #$20
    rep #$10
    .a8
    .i16

    pea $0000
    pld

    pha                     ; Salva SFX ID
    lda #$00
    pha
    plb                     ; DBR = $00

    lda Audio_Initialized
    beq @SkipSFX

    ; 1. Converte X na tela (0..255) -> Pan (0..15)
    lda SFX_Pan_Temp
    lsr a
    lsr a
    lsr a
    lsr a
    sta SFX_Pan_Temp

    ; 2. Drena fila pendente antes de enfileirar
    jsr spcProcess

    ; 3. Alterna canais 6 e 7 (polifonia de 2 SFX simultaneos; 0..5 p/ musica)
    lda SFX_Channel_Next
    and #$01
    ora #$06                ; Canal 6 ou 7
    tax
    inc SFX_Channel_Next

    lda SFX_Pan_Temp        ; A = Pan calculado (0=Esquerda .. 15=Direita)
    jsr spcFxParams

    ; 4. Seleciona pitch organicamente variado (34..38) e dispara o SFX
    ;A variação de pitch (tom/frequência) serve para evitar o chamado "efeito metralhadora" (machine-gun effect) — aquela sensação artificial e robótica de ouvir exatamente a mesma gravação .wav repetida várias vezes seguidas quando você atira rápido ou acerta um combo de golpes. Pequenas alterações de ±1 ou ±2 semitons fazem cada disparo ou porretada parecer um impacto físico único, sem fadigar o ouvido do jogador.
    lda SFX_Pitch_Index
    inc SFX_Pitch_Index
    and #$07                ; Indice ciclico 0..7
    xba
    lda #$00
    xba                     ; Garante byte alto B = $00 antes de tax em 16-bit!
    tax
    lda f:SFX_Pitch_Table, x
    tay                     ; Y = Pitch variado (34..38)

    pla                     ; Recupera SFX ID
    and #$0F
    xba
    lda #$00
    xba                     ; Garante byte alto B = $00 antes de tax em 16-bit!
    tax                     ; X = SFX ID (0..5)
    lda #SFX_DEFAULT_VOLUME ; A = Volume (15)
    jsr spcEffect
    bra @Done


@SkipSFX:
    pla

@Done:
    pld
    ply
    plx
    plb
    plp
    rts
.endproc

; ----------------------------------------------------------------------------
; UpdateAudio (1x por frame no GameLoop)
; ----------------------------------------------------------------------------
.proc UpdateAudio
    php
    phb
    phd
    sep #$20
    rep #$10
    .a8
    .i16

    pea $0000
    pld

    lda #$00
    pha
    plb

    lda Audio_Initialized
    beq @SkipUpdate

    jsr spcProcess

@SkipUpdate:
    pld
    plb
    plp
    rts
.endproc
