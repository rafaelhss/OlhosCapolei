.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     UpdateFloorHDMA
.export     UpdateGameOverMosaic
.export     UpdateHitMosaic
.export     ApplyEffectsHDMA
.export     UpdateRaveColorMath
.export     UpdateSuperSequence
.export     ApplyBossVictoryDimEffect
.export     UpdateStageFadeIn
.export Stage_Fade_In


;----- Imports -----------------------------------------------------------------
.import     Rave_Mode_Active, Rave_Timer, Rave_Color_Idx
.import     Super_Intro_Timer, Super_Rave_Timer, Go_Quote_Mode
.import     ExecuteSuperScreenDamage, ForceAllEnemiesResting
.import     Camera_X
.import     Mosaic_Timer
.import     Mosaic_Level

;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "Registers.inc"

;----- WRAM Buffers & Scratch --------------------------------------------------
.segment "BSS"

Stage_Fade_In: .res 1

HDMA_Floor_Table: .res 34
.export HDMA_Floor_Table

TempWord0: .res 2
TempWord1: .res 2
TempWord2: .res 2

;----- ROM Tables --------------------------------------------------------------
.segment "RODATA"

; Tabela de cores RGB555 (5 bits por canal: 0..31) estilo luz de boate
Rave_Colors_Table:
        ;      R,   G,   B
        .byte 28,  0, 28        ; Rosa choque / Magenta
        .byte  0, 26, 28        ; Ciano elétrico
        .byte  8, 28,  4        ; Verde neon
        .byte 28, 22,  0        ; Amarelo strobe
        .byte 14,  0, 30        ; Roxo ultravioleta
        .byte 28,  6,  0        ; Laranja quente
RAVE_COLOR_COUNT = 6


; Tabela HDMA Suave para COLDATA ($2132) - Passos de 1 unidade (sem degraus visíveis)
HDMA_Gradient_Table:
        ; --- Céu (Y = 0..63): degradê contínuo desde o topo, bem sutil ---
        .byte 8, $E0 | 8
        .byte 8, $E0 | 7
        .byte 8, $E0 | 6
        .byte 8, $E0 | 5
        .byte 8, $E0 | 4
        .byte 8, $E0 | 3
        .byte 8, $E0 | 2
        .byte 8, $E0 | 1
        .byte 32, $E0 | 0                ; Resto do céu (Y = 64..95) limpo

        ; --- Prédios e Calçada (Y = 96..159) ---
        .byte 64, $E0 | 0

        ; --- Rua / Chão (Y = 160..223): sombra progressiva ---
        .byte 8, $E0 | 0
        .byte 8, $E0 | 1
        .byte 8, $E0 | 2
        .byte 8, $E0 | 3
        .byte 8, $E0 | 4
        .byte 8, $E0 | 5
        .byte 8, $E0 | 6
        .byte 8, $E0 | 7
        .byte 0                         ; Terminador HDMA

.segment "CODE"

; =============================================================================
;   ApplyEffectsHDMA (Chamado no V-Blank / NMIHandler)
;   Configura e dispara Canal 6 (Degradê COLDATA) e Canal 7 (Chão 2.5D BG1HOFS)
; =============================================================================
.proc ApplyEffectsHDMA
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz HDMAEN                      ; Desliga HDMA antes de reconfigurar

        lda Rave_Mode_Active
        bne @SkipGradientHDMA

        ; --- CANAL 6: DEGRADÊ DE COR ($2132 - COLDATA) ---
        lda #$00
        sta DMAP6
        lda #$32
        sta BBAD6
        ldx #.loword(HDMA_Gradient_Table)
        stx A1T6L
        lda #^HDMA_Gradient_Table
        sta A1T6B

@SkipGradientHDMA:
        ; --- CANAL 7: PERSPECTIVA 2.5D DO CHÃO ($210E - BG1HOFS) ---
        lda #$02
        sta DMAP7
        lda #$0D
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B

        ; Liga Canal 7 e, se Rave estiver desligado, Canal 6
        lda Rave_Mode_Active
        bne @OnlyFloorHDMA
        lda #$C0
        sta HDMAEN
        bra @DoneHDMA
@OnlyFloorHDMA:
        lda #$80
        sta HDMAEN
@DoneHDMA:
        plp
        rts
.endproc

; =============================================================================
;   UpdateFloorHDMA
;   Calcula a tabela de paralaxe 2.5D por faixa de scanline para o chão (BG1)
; =============================================================================
.proc UpdateFloorHDMA
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; --- Topo da tela (Scanlines 0..159 = 128 + 32 linhas a 1.0x) ---
        lda #$80
        sta HDMA_Floor_Table + 0
        lda Camera_X
        sta HDMA_Floor_Table + 1
        lda Camera_X + 1
        sta HDMA_Floor_Table + 2

        lda #32
        sta HDMA_Floor_Table + 3
        lda Camera_X
        sta HDMA_Floor_Table + 4
        lda Camera_X + 1
        sta HDMA_Floor_Table + 5

        ; --- Calcula parcelas base em 16-bit ---
        rep #$20
        .a16
        lda Camera_X
        lsr                             ; A = CamX / 2
        sta TempWord0                   ; TempWord0 = 0.5x
        lsr                             ; A = CamX / 4
        sta TempWord1                   ; TempWord1 = 0.25x
        lsr                             ; A = CamX / 8
        sta TempWord2                   ; TempWord2 = 0.125x

        ; Faixa 1 (Y=160..167): 1.125x = CamX + 0.125x
        lda Camera_X
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 7

        ; Faixa 2 (Y=168..175): 1.250x = CamX + 0.25x
        lda Camera_X
        clc
        adc TempWord1
        sta HDMA_Floor_Table + 10

        ; Faixa 3 (Y=176..183): 1.375x = CamX + 0.25x + 0.125x
        lda Camera_X
        clc
        adc TempWord1
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 13

        ; Faixa 4 (Y=184..191): 1.500x = CamX + 0.5x
        lda Camera_X
        clc
        adc TempWord0
        sta HDMA_Floor_Table + 16

        ; Faixa 5 (Y=192..199): 1.625x = CamX + 0.5x + 0.125x
        lda Camera_X
        clc
        adc TempWord0
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 19

        ; Faixa 6 (Y=200..207): 1.750x = CamX + 0.5x + 0.25x
        lda Camera_X
        clc
        adc TempWord0
        clc
        adc TempWord1
        sta HDMA_Floor_Table + 22

        ; Faixa 7 (Y=208..215): 1.875x = (CamX * 2) - 0.125x
        lda Camera_X
        asl
        sec
        sbc TempWord2
        sta HDMA_Floor_Table + 25

        ; Faixa 8 (Y=216..223): 2.000x = CamX * 2
        lda Camera_X
        asl
        sta HDMA_Floor_Table + 28

        ; --- Preenche as alturas (8 linhas cada) e o terminador ---
        sep #$20
        .a8
        lda #8
        sta HDMA_Floor_Table + 6
        sta HDMA_Floor_Table + 9
        sta HDMA_Floor_Table + 12
        sta HDMA_Floor_Table + 15
        sta HDMA_Floor_Table + 18
        sta HDMA_Floor_Table + 21
        sta HDMA_Floor_Table + 24
        sta HDMA_Floor_Table + 27

        stz HDMA_Floor_Table + 30       ; Terminador (0 linhas)

        plp
        rts
.endproc

; =============================================================================
;   UpdateGameOverMosaic
;   Aumenta progressivamente o pixelamento em BG1 e BG2 durante o Game Over
; =============================================================================
.proc UpdateGameOverMosaic
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Mosaic_Level
        cmp #10                         ; Já chegou no tamanho máximo ?
        beq @ApplyRegister              ; Se sim, apenas mantém o efeito ativo

        inc Mosaic_Timer
        lda Mosaic_Timer
        cmp #3                          ; Velocidade: sobe 1 nível a cada 3 frames (~0.75s total)
        bcc @ApplyRegister

        stz Mosaic_Timer
        inc Mosaic_Level

@ApplyRegister:
        lda Mosaic_Level
        asl
        asl
        asl
        asl                             ; Desloca nível (0..15) para os bits altos (SSSS0000)
        ora #$03                        ; Aplica apenas em BG1 + BG2 (mantém BG3/GAME OVER nítido!)
        sta MOSAIC                      ; $2106
        plp
        rts
.endproc

; =============================================================================
;   UpdateHitMosaic
;   Decai o mosaico de impacto (hitstun no herói) frame a frame até 0
; =============================================================================
.proc UpdateHitMosaic
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Mosaic_Level
        beq @Done                       ; Se já é 0, não faz nada

        dec Mosaic_Level                ; Cai 1 nível por frame (5 -> 4 -> 3 -> 2 -> 1 -> 0)
        lda Mosaic_Level
        asl
        asl
        asl
        asl                             ; Move para os bits altos (SSSS0000)
        ora #$03                        ; Afeta apenas BG1 e BG2 (mantém HUD/BG3 nítido)
        sta MOSAIC                      ; $2106
@Done:
        plp
        rts
.endproc


.proc UpdateRaveColorMath
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Rave_Mode_Active
        beq @DisableRave

        ; Configura Color Math: Half-Add + Fixed Color em BG1, BG2, BG3, OBJ e Backdrop
        stz CGSWSEL             ; $2130 = $00 (Fixed Color enabled everywhere)
        lda #$7F                ; $2131 = %01111111 (Add + Half + All layers)
        sta CGADSUB

        ; Controla a velocidade da batida (avança índice a cada 8 frames)
        inc Rave_Timer
        lda Rave_Timer
        and #%00000111
        bne @ApplyCurrentColor

        ; Avança o índice de cor (0..5)
        lda Rave_Color_Idx
        inc a
        cmp #RAVE_COLOR_COUNT
        bcc @StoreIdx
        lda #0
@StoreIdx:
        sta Rave_Color_Idx

@ApplyCurrentColor:
        ; Calcula X = Rave_Color_Idx * 3 em 16-bit puro (sem tocar em DP)
        rep #$20
        .a16
        lda Rave_Color_Idx
        and #$00FF
        sta TempWord0
        asl a
        clc
        adc TempWord0
        tax
        sep #$20
        .a8

        lda f:Rave_Colors_Table, x
        ora #$20
        sta COLDATA

        lda f:Rave_Colors_Table+1, x
        ora #$40
        sta COLDATA

        lda f:Rave_Colors_Table+2, x
        ora #$80
        sta COLDATA

        plp
        rts

@DisableRave:
        lda #$02                ; Restaura Color Math do degradê (Sub Screen = Fixed Color)
        sta CGSWSEL
        lda #$A3                ; Subtrai COLDATA do Backdrop ($00), BG1 e BG2
        sta CGADSUB
        plp
        rts

.endproc

; =============================================================================
;   UpdateSuperSequence
;   Controla a máquina de estados do Super: Intro -> Rave -> Impacto
; =============================================================================
.proc UpdateSuperSequence
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; Fase A: Intro com Britney 64x64 + "LET'S HAVE A TECHNO PARTY!"
        lda Super_Intro_Timer
        beq @CheckRavePhase

        dec Super_Intro_Timer
        beq @StartRavePhase             ; Terminou a intro -> inicia Rave!

        jsr ForceAllEnemiesResting      ; Mantém inimigos em resting durante o aviso
        bra @Done

@StartRavePhase:
        stz Go_Quote_Mode               ; Reseta modo da frase para o GO! normal
        lda #1
        sta Rave_Mode_Active
        stz Rave_Timer
        stz Rave_Color_Idx

        rep #$20
        .a16
        lda #180                        ; 180 frames = 3 segundos de Rave
        sta Super_Rave_Timer
        sep #$20
        .a8
        jsr ForceAllEnemiesResting
        bra @Done

        ; Fase B: Rave ativa
@CheckRavePhase:
        rep #$20
        .a16
        lda Super_Rave_Timer
        beq @Done

        dec a
        sta Super_Rave_Timer
        beq @TriggerSuperImpact         ; Chegou a 0 -> dispara terremoto e dano!

        sep #$20
        .a8
        jsr ForceAllEnemiesResting
        bra @Done

@TriggerSuperImpact:
        sep #$20
        .a8
        stz Rave_Mode_Active            ; Desliga luzes de boate
        jsr ExecuteSuperScreenDamage    ; Treme a tela e aplica dano!

@Done:
        plp
        rts
.endproc


; =============================================================================
;   ApplyBossVictoryDimEffect
;   Escurece BG1, BG2 e Backdrop via Color Math (mantém BG3 e OBJ 100% acesos)
; =============================================================================
.proc ApplyBossVictoryDimEffect
        php
        sep #$20
        .a8

        stz HDMAEN              ; Desliga HDMA do Canal 6 para não sobrescrever COLDATA ($2132)
        stz TS                  ; $212D = $00 (Sub Screen usa apenas cor fixa)
        stz CGSWSEL             ; $2130 = $00 (Habilita Color Math com COLDATA)

        lda #$A3                ; Subtração ($80) em Backdrop ($20) + BG2 ($02) + BG1 ($01)
        sta CGADSUB             ; (Deixa BG3 [$04] e Sprites [$10] fora do escurecimento!)

        lda #($E0 | $0E)        ; Subtrai 14/31 (~45%) dos canais R, G e B
        sta COLDATA             ; Ajuste $0E entre $08 (leve) e $16 (bem escuro)

        plp
        rts
.endproc

; =============================================================================
;   UpdateStageFadeIn
;   Aumenta o brilho mestre ($2100 / INIDISP) de 0 até $0F a cada 2 frames
; =============================================================================
.proc UpdateStageFadeIn
        php
        sep #$20
        .a8

        lda Stage_Fade_In
        beq @Done
        inc Stage_Fade_In
        lda Stage_Fade_In
        lsr                     ; Sobe 1 nível de brilho a cada 2 frames (~0,5s)
        cmp #$10                ; Passou de $0F (15)?
        bcc @Apply
        stz Stage_Fade_In       ; Finaliza o fade-in
        lda #$0F                ; Trava no brilho máximo ($0F)
@Apply:
        sta INIDISP
@Done:
        plp
        rts
.endproc
