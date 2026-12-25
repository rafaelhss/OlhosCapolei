; -----------------------------------------------------------------------------
;   File: MiniCrabSwarm.s
;   Description: Environmental Hazard - Waterfall Swarm of 16x16 Mini Crabs
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16
.export     TriggerMiniCrabSwarm
.export     UpdateMiniCrabSwarm
.export     DrawMiniCrabSwarm
.export     ClearMiniCrabSwarm

.export     Swarm_Prep_Timer, Swarm_Base_X
.export     MiniCrab_Active, MiniCrab_X_Off, MiniCrab_Y

.import     Camera_X
.import     FrameCounter
.import     rand

.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"
.include    "DirectPage.inc"

SWARM_PREP_DURATION     = 120   ; 2 segundos de aviso no topo (Y=96)
SWARM_DURATION          = 240   ; 4 segundos de descida contínua
SWARM_BOTTOM_Y          = 224   ; Borda inferior da tela (224px NTSC)
MINI_CRAB_TILE          = $20   ; Tile 16x16 da página 01
MINI_CRAB_ATTR_A        = $31   ; Paleta 0, prioridade 3, sem flip
MINI_CRAB_ATTR_B        = $71   ; Paleta 0, prioridade 3, H-Flip

.segment "BSS"
Swarm_Prep_Timer:       .res 1                  ; Timer de aviso parado no topo
Swarm_Timer:            .res 1                  ; Timer global da descida (180 -> 0)
Swarm_Base_X:           .res 2
MiniCrab_Active:        .res SWARM_COUNT
MiniCrab_X_Off:         .res SWARM_COUNT
MiniCrab_Y:             .res SWARM_COUNT
MiniCrab_Speed:         .res SWARM_COUNT

.segment "CODE"

; =============================================================================
;   TriggerMiniCrabSwarm (Entrada: A 16-bit = X mundial da faixa)
; =============================================================================
.proc TriggerMiniCrabSwarm
        rep #$20
        .a16
        sta Swarm_Base_X
        sep #$20
        .a8

        lda #SWARM_PREP_DURATION
        sta Swarm_Prep_Timer
        lda #SWARM_DURATION
        sta Swarm_Timer

        ldx #0
@InitLoop:
        cpx #SWARM_COUNT
        bcs @Done

        lda #1
        sta MiniCrab_Active, x

        ; X aleatório dentro da faixa de 128px (0..127)
        phx
        jsr rand
        plx
        and #$7F
        sta MiniCrab_X_Off, x

        ; Os 8 primeiros aparecem JÁ visíveis em SWARM_TOP_Y (96) como aviso!
        ; Os 8 seguintes ficam escalonados acima para formar a cachoeira depois
        cpx #(SWARM_COUNT / 2)
        bcc @InitFrontLine

        phx
        jsr rand
        plx
        and #$2F                        ; 0..47px acima de SWARM_TOP_Y
        clc
        adc #16
        sta z:DP_TEMP_00
        lda #SWARM_TOP_Y
        sec
        sbc z:DP_TEMP_00
        sta MiniCrab_Y, x
        bra @InitSpeed

@InitFrontLine:
        lda #SWARM_TOP_Y
        sta MiniCrab_Y, x

@InitSpeed:
        phx
        jsr rand
        plx
        and #$03                        ; 0..3
        cmp #$03
        bcc @AddBaseSpeed
        lda #$01                        ; Transforma 3 em 1 (distribuição: 2, 3, 4, 3)
@AddBaseSpeed:
        clc
        adc #2                          ; Resultado final: 2, 3 ou 4 px/frame
        sta MiniCrab_Speed, x


        inx
        bra @InitLoop

@Done:
        rts
.endproc

; =============================================================================
;   UpdateMiniCrabSwarm
; =============================================================================
.proc UpdateMiniCrabSwarm
        ; Se estiver na fase de aviso (Preparing), apenas decrementa o timer e segura no topo
        lda Swarm_Prep_Timer
        beq @CheckActiveSwarm
        dec a
        sta Swarm_Prep_Timer
        rts

@CheckActiveSwarm:
        lda Swarm_Timer
        beq @UpdatePositions
        dec a
        sta Swarm_Timer

@UpdatePositions:
        ldx #0
@Loop:
        cpx #SWARM_COUNT
        bcs @Done

        lda MiniCrab_Active, x
        beq @Next

        ; Desce Y += Speed
        lda MiniCrab_Y, x
        clc
        adc MiniCrab_Speed, x
        sta MiniCrab_Y, x

        cmp #SWARM_BOTTOM_Y
        bcc @Next

        ; Se o timer de 3s ainda está ativo, volta pro topo (Y = 96) com novo X aleatório!
        lda Swarm_Timer
        beq @DeactivateCrab

        lda #SWARM_TOP_Y
        sta MiniCrab_Y, x

        phx
        jsr rand
        plx
        and #$7F
        sta MiniCrab_X_Off, x
        bra @Next

@DeactivateCrab:
        lda #0
        sta MiniCrab_Active, x

@Next:
        inx
        bra @Loop

@Done:
        rts
.endproc

; =============================================================================
;   DrawMiniCrabSwarm (Entrada: X = OAM index | Saída: X = OAM index atualizado)
; =============================================================================
.proc DrawMiniCrabSwarm
        ldy #0
@Loop:
        cpy #SWARM_COUNT
        bcs @Done

        lda MiniCrab_Active, y
        beq @Next

        lda MiniCrab_Y, y
        cmp #SWARM_TOP_Y
        bcc @Next

        rep #$20
        .a16
        lda MiniCrab_X_Off, y
        and #$00FF
        clc
        adc Swarm_Base_X
        sec
        sbc Camera_X
        cmp #$0100
        bcs @Skip16                     ; Ignora se X < 0 (negativo em 16-bit) ou X >= 256
        sep #$20
        .a8
        sta z:DP_TEMP_00
        bra @ApplyPrepShake

@Skip16:
        sep #$20
        .a8
        bra @Next

@ApplyPrepShake:


@VisibleX:
        sep #$20
        .a8
        sta z:DP_TEMP_00

        ; Durante o aviso (Swarm_Prep_Timer > 0), treme +/- 1px para chamar atenção!
        lda Swarm_Prep_Timer
        beq @WriteOAM
        lda FrameCounter
        and #$02
        beq @WriteOAM
        inc z:DP_TEMP_00

@WriteOAM:
        cpx #508
        bcs @Done

        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda MiniCrab_Y, y
        sta OAMMIRROR, x
        inx
        lda #MINI_CRAB_TILE
        sta OAMMIRROR, x
        inx

        ; Bate as patinhas 2x mais rápido durante o aviso!
        lda Swarm_Prep_Timer
        beq @NormalAnimSpeed
        lda FrameCounter
        and #$04
        bra @CheckAnimBit
@NormalAnimSpeed:
        lda FrameCounter
        and #$08
@CheckAnimBit:
        bne @UseAttrB
        lda #MINI_CRAB_ATTR_A
        bra @StoreAttr
@UseAttrB:
        lda #MINI_CRAB_ATTR_B
@StoreAttr:
        sta OAMMIRROR, x
        inx

@Next:
        iny
        bra @Loop

@Done:
        rts
.endproc

; =============================================================================
;   ClearMiniCrabSwarm (Limpa todos os mini caranguejos ativos — ex: durante Super)
; =============================================================================
.proc ClearMiniCrabSwarm
        stz Swarm_Prep_Timer
        stz Swarm_Timer

        ldx #0
@Loop:
        cpx #SWARM_COUNT
        bcs @Done
        stz MiniCrab_Active, x
        inx
        bra @Loop
@Done:
        rts
.endproc
