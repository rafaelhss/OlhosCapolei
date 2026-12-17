; -----------------------------------------------------------------------------
;   File: MediumCrab.s
;   Description: Inimigo 32x16 com cabeca aleatoria (4 opcoes) que cai e quica
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Audio.inc"

.export MediumCrabA, MediumCrabB, MediumCrabC, MediumCrabD
.export MediumCrab_Pool
.export InitAllMediumCrabs
.export SpawnMediumCrab
.export UpdateAllMediumCrabs
.export DrawSingleMediumCrab

.import BigHero
.import Camera_X
.import FrameCounter

; Constantes de fisica da parabola (~64px altura, ~76px distancia X por quique)
MEDIUM_CRAB_SPEED_X   = 2               ; Move 2px/frame para a esquerda
MEDIUM_CRAB_JUMP_VEL  = <(-8)           ; Impulso vertical inicial (-8 px/frame)
MEDIUM_CRAB_DROP_VEL  = 2               ; Velocidade de queda inicial suave do ceu
MEDIUM_CRAB_DROP_MAX  = 4               ; Velocidade maxima da queda inicial
MEDIUM_CRAB_TILE_L    = $6C             ; Tile esquerdo do corpo (segunda folha)
MEDIUM_CRAB_TILE_R    = $6E             ; Tile direito do corpo (segunda folha)
MEDIUM_CRAB_ATTR      = $31             ; Paleta 0, Prioridade 3, Pagina 1 ($1000)

; Estados internos do MediumCrab
MEDIUM_STATE_FALLING  = STATE_SPAWNING  ; Caindo do ceu (hurtbox/hitbox desligadas)
MEDIUM_STATE_BOUNCING = STATE_WALKING   ; Quicando no chao (hurtbox/hitbox ligadas)

.segment "RODATA"
MediumCrab_Pool:
        .word .loword(MediumCrabA)
        .word .loword(MediumCrabB)
        .word .loword(MediumCrabC)
        .word .loword(MediumCrabD)

; 4 opcoes de tiles de cabeca 16x16 na segunda folha ($1000)
MediumCrab_Head_Tiles:
        .byte $4C, $4E, $E0, $8A

.segment "BSS"
MediumCrabA: .tag MediumCrabStruct
MediumCrabB: .tag MediumCrabStruct
MediumCrabC: .tag MediumCrabStruct
MediumCrabD: .tag MediumCrabStruct

; Armazena o tile da cabeca escolhida aleatoriamente para cada um dos 4 slots
MediumCrab_Head_Slots: .res 4
MediumCrab_RNG_Counter: .res 1

.segment "CODE"

; =============================================================================
;   InitAllMediumCrabs
;   Zera e marca os 4 slots como STATE_DEAD
; =============================================================================
.proc InitAllMediumCrabs
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz MediumCrab_RNG_Counter

        ldx #0
@Loop:
        cpx #(MEDIUM_CRAB_POOL_COUNT * 2)
        bcs @Done

        rep #$20
        .a16
        lda f:MediumCrab_Pool, x
        tay
        sep #$20
        .a8

        lda #STATE_DEAD
        sta a:MediumCrabStruct::State, y
        lda #0
        sta a:MediumCrabStruct::Dying_Timer, y
        sta a:MediumCrabStruct::Vel_Y, y

        inx
        inx
        bra @Loop

@Done:
        plp
        rts
.endproc

; =============================================================================
;   SpawnMediumCrab
;   Entrada: A (.a8) = Base_Ground_Y desejado (linha dos pes no chao)
;            Opcional: z:DP_TEMP_00 (16-bit) = Offset X extra alem de Camera_X + 224
; =============================================================================
.proc SpawnMediumCrab
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; Limita Ground_Y a faixa valida dos pes na rua (144..207)
        cmp #(STREET_TOP_Y + 48)
        bcs @CheckMaxY
        lda #(STREET_TOP_Y + 48)
@CheckMaxY:
        cmp #(STREET_BOTTOM_Y + 48)
        bcc @SaveGroundY
        lda #(STREET_BOTTOM_Y + 48)
@SaveGroundY:
        sta z:DP_TEMP_02                ; Salva Ground_Y validado

        ; Procura um slot livre (STATE_DEAD)
        ldx #0
@FindSlot:
        cpx #(MEDIUM_CRAB_POOL_COUNT * 2)
        bcs @NoFreeSlot

        rep #$20
        .a16
        lda f:MediumCrab_Pool, x
        tay
        sep #$20
        .a8

        lda a:MediumCrabStruct::State, y
        cmp #STATE_DEAD
        beq @SlotFound

        inx
        inx
        bra @FindSlot

@SlotFound:
        rep #$20
        .a16
        ; Escolhe aleatoriamente 1 das 4 cabecas ($4C, $4E, $E0, $8A)
        ; Usa FrameCounter + Camera_X + contador interno para variar mesmo em spawns simultaneos
        lda FrameCounter
        clc
        adc Camera_X
        adc MediumCrab_RNG_Counter
        inc MediumCrab_RNG_Counter
        and #$03
        phx
        tax
        lda f:MediumCrab_Head_Tiles, x
        sta a:MediumCrab_Head_Slots, x
        plx

        ; Nasce visivel na borda direita da tela (Camera_X + 224) + offset opcional
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #224
        clc
        adc z:DP_TEMP_00
        sta a:MediumCrabStruct::X_Pos, y
        sep #$20
        .a8

        lda z:DP_TEMP_02
        sta a:MediumCrabStruct::Base_Ground_Y, y

        ; Comeca no topo da tela (Y_Pos = 28 -> cabeca visivel no topo sem wrap)
        lda #28
        sta a:MediumCrabStruct::Y_Pos, y

        lda #MEDIUM_CRAB_DROP_VEL
        sta a:MediumCrabStruct::Vel_Y, y

        ; Entra caindo do ceu com hurtbox/hitbox desligadas!
        lda #MEDIUM_STATE_FALLING
        sta a:MediumCrabStruct::State, y
        lda #0
        sta a:MediumCrabStruct::Dying_Timer, y

@NoFreeSlot:
        plp
        rts
.endproc

; =============================================================================
;   UpdateAllMediumCrabs
;   Atualiza queda inicial do ceu e movimento parabolico continuo
; =============================================================================
.proc UpdateAllMediumCrabs
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@Loop:
        cpx #(MEDIUM_CRAB_POOL_COUNT * 2)
        bcs @Done

        phx
        rep #$20
        .a16
        lda f:MediumCrab_Pool, x
        tay
        sep #$20
        .a8

        jsr @UpdateSingle
        plx

        inx
        inx
        bra @Loop

@Done:
        plp
        rts

@UpdateSingle:
        lda a:MediumCrabStruct::State, y
        cmp #STATE_DEAD
        beq @ExitSingle

        cmp #MEDIUM_STATE_FALLING
        beq @FallingFromSky

        cmp #STATE_DYING
        bne @ActiveBounce

        ; --- ESTADO MORRENDO (pisca por 20 frames e some) ---
        lda a:MediumCrabStruct::Dying_Timer, y
        inc a
        sta a:MediumCrabStruct::Dying_Timer, y
        cmp #20
        bcc @ExitSingle
        lda #STATE_DEAD
        sta a:MediumCrabStruct::State, y
@ExitSingle:
        rts

@FallingFromSky:
        ; Cai verticalmente na borda direita da tela sem mover X e sem boxes ativas
        lda a:MediumCrabStruct::Y_Pos, y
        clc
        adc a:MediumCrabStruct::Vel_Y, y
        sta a:MediumCrabStruct::Y_Pos, y

        ; Acelera suavemente a queda (+1 a cada 4 frames ate MEDIUM_CRAB_DROP_MAX)
        lda FrameCounter
        and #$03
        bne @CheckLanding
        lda a:MediumCrabStruct::Vel_Y, y
        cmp #MEDIUM_CRAB_DROP_MAX
        bcs @CheckLanding
        inc a
        sta a:MediumCrabStruct::Vel_Y, y

@CheckLanding:
        lda a:MediumCrabStruct::Y_Pos, y
        cmp a:MediumCrabStruct::Base_Ground_Y, y
        bcc @ExitSingle

        ; --- BATEU NO CHAO! LIGA AS BOXES E COMECA A QUICAR PARA A ESQUERDA ---
        lda a:MediumCrabStruct::Base_Ground_Y, y
        sta a:MediumCrabStruct::Y_Pos, y
        lda #MEDIUM_CRAB_JUMP_VEL
        sta a:MediumCrabStruct::Vel_Y, y
        lda #MEDIUM_STATE_BOUNCING
        sta a:MediumCrabStruct::State, y
        rts

@ActiveBounce:
        ; 1. Avanca para a esquerda (2 px/frame)
        rep #$20
        .a16
        lda a:MediumCrabStruct::X_Pos, y
        sec
        sbc #MEDIUM_CRAB_SPEED_X
        bcc @Despawn16                  ; Underflow no inicio da fase (X < 0)
        sta a:MediumCrabStruct::X_Pos, y

        ; Despawna se ja saiu totalmente pela esquerda da camera (X_Pos + 32 < Camera_X)
        clc
        adc #32
        cmp Camera_X
        bcc @Despawn16
        sep #$20
        .a8

        ; 2. Atualiza arco vertical (parabola)
        lda a:MediumCrabStruct::Y_Pos, y
        clc
        adc a:MediumCrabStruct::Vel_Y, y
        sta a:MediumCrabStruct::Y_Pos, y

        ; Gravidade (+1 na velocidade a cada 2 frames)
        lda FrameCounter
        and #$01
        bne @CheckBounceFloor
        lda a:MediumCrabStruct::Vel_Y, y
        clc
        adc #1
        sta a:MediumCrabStruct::Vel_Y, y

@CheckBounceFloor:
        ; So verifica quique se estiver descendo (Vel_Y >= 0)
        lda a:MediumCrabStruct::Vel_Y, y
        bmi @ExitSingle

        lda a:MediumCrabStruct::Y_Pos, y
        cmp a:MediumCrabStruct::Base_Ground_Y, y
        bcc @ExitSingle

        ; --- QUICA SEM PARAR COMO BOLA DE BORRACHA! ---
        lda a:MediumCrabStruct::Base_Ground_Y, y
        sta a:MediumCrabStruct::Y_Pos, y
        lda #MEDIUM_CRAB_JUMP_VEL
        sta a:MediumCrabStruct::Vel_Y, y
        rts

@Despawn16:
        sep #$20
        .a8
        lda #STATE_DEAD
        sta a:MediumCrabStruct::State, y
        rts
.endproc

; =============================================================================
;   DrawSingleMediumCrab
;   Chamado pelo Y-Sorting (DrawAllActorsSorted).
;   Entrada: Y = Ponteiro para MediumCrabStruct | X = Indice OAMMIRROR
; =============================================================================
.proc DrawSingleMediumCrab
        lda a:MediumCrabStruct::State, y
        cmp #STATE_DEAD
        bne @CheckDying
        jmp @Done

@CheckDying:
        ; Se estiver morrendo, pisca alternando frames
        cmp #STATE_DYING
        bne @CalcCoords
        lda a:MediumCrabStruct::Dying_Timer, y
        and #$01
        bne @CalcCoords
        jmp @Done

@CalcCoords:
        ; Descobre qual dos 4 slots (0..3) este ponteiro Y representa para pegar sua cabeca
        ; IMPORTANTE: usa a: (enderecamento absoluto 16-bit) porque DrawAllActorsSorted roda com D=$0200!
        rep #$20
        .a16
        tya
        cmp #.loword(MediumCrabA)
        beq @Slot0
        cmp #.loword(MediumCrabB)
        beq @Slot1
        cmp #.loword(MediumCrabC)
        beq @Slot2
        sep #$20
        .a8
        lda a:MediumCrab_Head_Slots + 3
        bra @SaveHeadTile
@Slot0:
        sep #$20
        .a8
        lda a:MediumCrab_Head_Slots + 0
        bra @SaveHeadTile
@Slot1:
        sep #$20
        .a8
        lda a:MediumCrab_Head_Slots + 1
        bra @SaveHeadTile
@Slot2:
        sep #$20
        .a8
        lda a:MediumCrab_Head_Slots + 2
@SaveHeadTile:
        sta z:DP_TEMP_03                ; Tile da cabeca deste slot ($4C, $4E, $E0 ou $8A)

        ; Screen_X = X_Pos - Camera_X (16-bit)
        rep #$20
        .a16
        lda a:MediumCrabStruct::X_Pos, y
        sec
        sbc Camera_X
        sta z:DP_TEMP_06_WORD           ; Screen_X assinado

        ; Culling horizontal: visivel se -32 <= Screen_X < 256
        clc
        adc #32
        cmp #(256 + 32)
        sep #$20
        .a8
        bcc @CalcBodyY
        jmp @Done

@CalcBodyY:
        ; Screen_Y = Y_Pos - 16 (topo do corpo 32x16)
        lda a:MediumCrabStruct::Y_Pos, y
        sec
        sbc #16
        sta z:DP_TEMP_02                ; Body_Screen_Y

        ; --- 1. CABECA NO MEIO EM X (+8px) E EM CIMA DESLOCADA 4PX PRA BAIXO (Body_Y - 12) ---
        ; Desenhada antes do corpo para ficar na frente na prioridade OAM!
        lda z:DP_TEMP_02
        sec
        sbc #12                         ; Topo da cabeca = (Y_Pos - 16) - 16 + 4 = Y_Pos - 28
        cmp #224
        bcs @DrawLeftBody               ; Evita wrap no topo da tela
        sta z:DP_TEMP_04                ; Head_Screen_Y

        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        clc
        adc #8                          ; Centralizada no meio do sprite de 32px ((32 - 16)/2 = 8)
        cmp #256
        sep #$20
        .a8
        bcs @DrawLeftBody

        cpx #512
        bcc @WriteHeadOAM
        jmp @Done

@WriteHeadOAM:
        sta OAMMIRROR, x                ; Byte 0: X + 8
        inx
        lda z:DP_TEMP_04
        sta OAMMIRROR, x                ; Byte 1: Body_Y - 12
        inx
        lda z:DP_TEMP_03                ; Byte 2: Tile sorteado ($4C, $4E, $E0 ou $8A)
        sta OAMMIRROR, x
        inx
        lda #MEDIUM_CRAB_ATTR           ; Byte 3: $31
        sta OAMMIRROR, x
        inx

@DrawLeftBody:
        ; --- 2. CORPO ESQUERDO ($6C) ---
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        cmp #256
        sep #$20
        .a8
        bcs @DrawRightBody              ; Se X < 0 ou X >= 256, pula tile esquerdo

        cpx #512
        bcs @Done
        sta OAMMIRROR, x                ; Byte 0: X
        inx
        lda z:DP_TEMP_02
        sta OAMMIRROR, x                ; Byte 1: Y
        inx
        lda #MEDIUM_CRAB_TILE_L         ; Byte 2: $6C
        sta OAMMIRROR, x
        inx
        lda #MEDIUM_CRAB_ATTR           ; Byte 3: $31
        sta OAMMIRROR, x
        inx

@DrawRightBody:
        ; --- 3. CORPO DIREITO ($6E) ---
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        clc
        adc #16
        cmp #256
        sep #$20
        .a8
        bcs @Done

        cpx #512
        bcs @Done
        sta OAMMIRROR, x                ; Byte 0: X + 16
        inx
        lda z:DP_TEMP_02
        sta OAMMIRROR, x                ; Byte 1: Y
        inx
        lda #MEDIUM_CRAB_TILE_R         ; Byte 2: $6E
        sta OAMMIRROR, x
        inx
        lda #MEDIUM_CRAB_ATTR           ; Byte 3: $31
        sta OAMMIRROR, x
        inx

@Done:
        rts
.endproc
