.p816
.a8
.i16

.include "Audio.inc"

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

SFX_DEFAULT_PITCH  = 36     ; C5 (16000 Hz original do OpenMPT)
SFX_DEFAULT_VOLUME = 15     ; Volume maximo do canal SFX (0-15)

.segment "BSS"
Audio_Initialized: .res 1

.segment "CODE"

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
    pld                     ; Garante Direct Page (D) = $0000 para Zero Page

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

    ; 4. Configura voz 7 do DSP inicialmente com pan central (7)
    lda #7
    ldx #7
    jsr spcFxParams

    ; 5. Destrava MVOL no S-DSP real iniciando Pattern 0 e parando em seguida
    ;    (evita que o Pattern 0 rode em loop de 10s e ocupe as vozes com eco!)
    lda #0
    jsr spcSetModuleVolume
    lda #0
    jsr spcPlay
    jsr spcFlush

    ldx #$FFFF
@WaitDSPReady:
    dex
    bne @WaitDSPReady

    ; Para o sequenciador do Pattern 0 mantendo o DSP destravado
    jsr spcStop
    jsr spcFlush

    ; 6. Aplica volume global maximo (0-127) e envia tudo via spcFlush
    lda #127
    jsr spcGlobalVolume
    jsr spcFlush

    lda #1
    sta Audio_Initialized

@AlreadyInitialized:
    pld
    plb
    plp
    rts
.endproc

; Adicione na secao .segment "BSS" (junto a Audio_Initialized):
SFX_Channel_Next: .res 1

; ----------------------------------------------------------------------------
; PlaySFX
; Drena a fila pendente, rotaciona o canal DSP (0..7) e dispara o SFX.
; Entrada: A (8-bit) = ID do SFX (0 a 5)
; ----------------------------------------------------------------------------
.proc PlaySFX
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
    pld                     ; Garante D = $0000

    pha                     ; Salva SFX ID (0..5) na pilha
    lda #$00
    pha
    plb                     ; Garante DBR = $00

    lda Audio_Initialized
    beq @SkipSFX

    ; 1. Drena mensagem anterior pendente na fila antes de enfileirar nova
    jsr spcProcess

    ; 2. Rotaciona o canal DSP (0 -> 1 -> ... -> 7 -> 0) para nunca prender vozes
    lda SFX_Channel_Next
    and #$07
    tax                     ; X = canal DSP (0..7)
    inc SFX_Channel_Next
    lda #7                  ; A = Pan central (7)
    jsr spcFxParams

    ; 3. Enfileira o disparo do efeito sonoro
    pla                     ; Recupera SFX ID (0..5)
    and #$0F
    tax                     ; X = SFX ID (0..5)
    lda #SFX_DEFAULT_VOLUME ; A = volume (15)
    ldy #SFX_DEFAULT_PITCH  ; Y = pitch (36 = C5)
    jsr spcEffect
    bra @Done

@SkipSFX:
    pla                     ; Limpa pilha antes de sair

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
