.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     UpdateFloorHDMA
.export     UpdateGameOverMosaic
.export     UpdateHitMosaic
.export     ApplyEffectsHDMA

;----- Imports -----------------------------------------------------------------
.import     Camera_X
.import     Mosaic_Timer
.import     Mosaic_Level

;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "Registers.inc"

;----- WRAM Buffers & Scratch --------------------------------------------------
.segment "BSS"
HDMA_Floor_Table: .res 34
.export HDMA_Floor_Table

TempWord0: .res 2
TempWord1: .res 2
TempWord2: .res 2

;----- ROM Tables --------------------------------------------------------------
.segment "RODATA"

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

        ; --- Canal 6: Degradê de Sombra/Céu ($2132 = COLDATA) ---
        lda #$00                        ; Modo 0: Escreve 1 byte no registrador
        sta DMAP6
        lda #<COLDATA                   ; $32 (byte baixo de $2132)
        sta BBAD6
        ldx #.loword(HDMA_Gradient_Table)
        stx A1T6L
        lda #^HDMA_Gradient_Table       ; Banco da ROM onde está a tabela
        sta A1T6B

        ; --- Canal 7: Paralaxe 2.5D do Chão ($210D = BG1HOFS) ---
        lda #$02                        ; Modo 2: Write-twice no mesmo registrador
        sta DMAP7
        lda #<BG1HOFS                   ; $0D (byte baixo de $210D)
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B                       ; Banco $00 (WRAM)

        ; --- Dispara Canais 6 e 7 simultaneamente ---
        lda #$C0                        ; Bit 7 (Canal 7) + Bit 6 (Canal 6)
        sta HDMAEN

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