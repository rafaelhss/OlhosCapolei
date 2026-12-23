.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.INCLUDE "Util.inc"
.include "Init.inc"

.INCLUDE "Weapon2.inc"
.include "MediumCrab.inc"


.export UpdateStageDirector
.export Tutorial_Script
.export Stage_Scripts_Table
.export Stage_Sky_Colors_Table

.import  Camera_X, Stage_Script_Ptr, Stage_Script_Idx
.import  Enemy_AI_Pool
.import  SetupWeaponStats
.import  TriggerMiniCrabSwarm
.import  Camera_Lock_X, Go_Sign_Timer, Go_Sign_Dirty, Go_Quote_Mode



.segment "RODATA"
STAGE_ENEMY_POOL_COUNT = 4

Tutorial_Script:
    ; --- BLOCO 1 (Cam_X = 0): Armas iniciais + VaderCrab (dropa Power-Up) ---
    .word 0, 110
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

     ; No BLOCO 1 (Cam_X = 0): Ensina andar, atacar e pegar armas
    .word ($1000 | 0), 240
    .byte QUOTE_TUT_MOVE_ATK, 0, 0, 0

    .word 0, 160
    .byte 155, (SPAWN_KIND_WEAPON | WEAPON_ID_WOOD), $00, $04

    .word 0, 210
    .byte 130, (ENEMY_TYPE_VADER | ENEMY_DROP_POWERUP), $00, 0


    ; Pirâmide de caixas em X = 230, Y = 140 que dropa Power-Up de HP ao quebrar:
    .word 0, 230
    .byte 140, (ENEMY_TYPE_CRATE | ENEMY_DROP_POWERUP), $00, 0

    ; Pirâmide de caixas em X = 300, Y = 155 que dropa o Colecionável ID 2:
    .word 250, 300
    .byte 155, (ENEMY_TYPE_CRATE | ENEMY_DROP_COLLECTIBLE), $00, 0


    .word ($8000 | 60), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 2 (Cam_X = 200): Corrente + MediumCrab (inimigo médio) ---
    .word 200, 340
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

    .word ($2000 | 200), 16
    .byte 175, 0, 0, 0

    ; ensina a defender
    .word ($1000 | 200), 240
    .byte QUOTE_TUT_DEFEND, 0, 0, 0



    ; --- BLOCO 3 (Cam_X = 400): Pistola + Arrastão de Mini Crabs (pequenos) ---
    .word 400, 540
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

    .word ($4000 | 400), 580
    .byte 0, 0, 0, 0

    ; --- BLOCO 4 (Cam_X = 600): Martelo + Dengue no chão (dropa Super) ---
    .word 600, 740
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $0E, $01

    .word 600, 810
    .byte 130, (ENEMY_TYPE_DENGUE | ENEMY_DROP_SUPER), $01, 0

    .word ($8000 | 650), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 5 (Cam_X = 850): Dengue Voador (dropa Colecionável) ---
    .word 850, 1060
    .byte 130, (ENEMY_TYPE_DENGUE_FLYING | ENEMY_DROP_COLLECTIBLE), $02, 0

    .word ($8000 | 900), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 6 (Cam_X = 1100): RapaNuiCrab (Stomper) ---
    .word 1100, 1310
    .byte 135, ENEMY_TYPE_RAPA, $03, 30

    .word ($8000 | 1150), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 7 (Cam_X = 1350): PennyCrab (Atirador de balões) ---
    .word 1350, 1560
    .byte 135, ENEMY_TYPE_PENNY, $00, 0

    .word ($8000 | 1400), 0
    .byte 0, 0, 0, 0

        ; --- BLOCO 8 (Cam_X = 1650): 2 VaderCrabs ---
    .word 1650, 1880
    .byte 120, ENEMY_TYPE_VADER, $00, 0
    .word 1650, 1910
    .byte 165, ENEMY_TYPE_VADER, $01, 15
    .word ($8000 | 1700), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 9 (Cam_X = 1950): 1 VaderCrab + 1 RapaNuiCrab ---
    .word 1950, 2180
    .byte 125, ENEMY_TYPE_VADER, $00, 0
    .word 1950, 2210
    .byte 165, ENEMY_TYPE_RAPA, $03, 20
    .word ($8000 | 2000), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 10 (Cam_X = 2250): 1 VaderCrab + 1 RapaNuiCrab + 1 PennyCrab ---
    .word 2250, 2480
    .byte 115, ENEMY_TYPE_VADER, $00, 0
    .word 2250, 2500
    .byte 145, ENEMY_TYPE_RAPA, $03, 15
    .word 2250, 2520
    .byte 175, ENEMY_TYPE_PENNY, $01, 30
    .word ($8000 | 2300), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 11 (Cam_X = 2550): 1 VaderCrab + 1 Dengue Flying ---
    .word 2550, 2780
    .byte 155, ENEMY_TYPE_VADER, $00, 0
    .word 2550, 2810
    .byte 115, ENEMY_TYPE_DENGUE_FLYING, $02, 15
    .word ($8000 | 2600), 0
    .byte 0, 0, 0, 0


    ; --- BLOCO 12 (Cam_X = 2850): 1 DengueCrab + 1 VaderCrab + 1 PennyCrab ---
    .word 2850, 3080
    .byte 115, ENEMY_TYPE_DENGUE, $00, 0
    .word 2850, 3100
    .byte 145, (ENEMY_TYPE_VADER | ENEMY_DROP_POWERUP), $01, 15
    .word 2850, 3120
    .byte 175, ENEMY_TYPE_PENNY, $02, 30
    .word ($8000 | 2900), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 13 (Cam_X = 3150): Quarteto Misto (Dengue + Vader + Penny + Rapa) ---
    .word 3150, 3380
    .byte 110, ENEMY_TYPE_DENGUE, $00, 0
    .word 3150, 3400
    .byte 132, ENEMY_TYPE_VADER, $01, 10
    .word 3150, 3420
    .byte 155, ENEMY_TYPE_PENNY, $02, 20
    .word 3150, 3440
    .byte 178, (ENEMY_TYPE_RAPA | ENEMY_DROP_SUPER), $03, 30
    .word ($8000 | 3200), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 14 (Cam_X = 3450): Desafio Final - 4 VaderCrabs ---
    .word 3450, 3680
    .byte 110, ENEMY_TYPE_VADER, $00, 0
    .word 3450, 3700
    .byte 132, ENEMY_TYPE_VADER, $01, 10
    .word 3450, 3720
    .byte 155, ENEMY_TYPE_VADER, $02, 20
    .word 3450, 3740
    .byte 178, ENEMY_TYPE_VADER, $03, 30
    .word ($8000 | 3500), 0
    .byte 0, 0, 0, 0

    ; Fim do Tutorial
    .word $FFFF


; Formato de cada evento (8 bytes):
; .word Trigger_Cam_X  (Quando Camera_X chegar aqui, a rachadura aparece)
; .word Spawn_World_X  (Posicao X no mundo onde o olho brota)
; .byte Spawn_World_Y  (Posicao Y no chao: 96..159)
; .byte Enemy_Type     (ENEMY_TYPE_RAPA, VADER ou DENGUE)
; .byte Attack_Sector  (0, 1, 2 ou 3)
; .byte Spawn_Delay    (0 = pula quando o heroi chegar perto! >0 = timer em frames)
.export Stage1_Script
Stage1_Script:
    
    ; Assim que o jogo comeca (Cam_X = 0), ja tem uma rachadura esperando em X = 180!
;      .word 0, 180
;      .byte 130, (ENEMY_TYPE_DENGUE_FLYING | ENEMY_DROP_SUPER), $00, 0      ; Dropa Power-up ao morrer!

     

    ; Arma logo no inicio (Cam_X = 0) em X = 120, Y = 150:
    ; Byte 5 = SPAWN_KIND_WEAPON | WEAPON_ID_*
    ; Byte 6 = Tile_ID ($6D = Pedra, $06 = Pau/Pistola/Corrente, $0E = Martelo)
    ; Byte 7 = Tile_Size / Layout ($01 = 1x1/2x2, $04 = 1x4 horizontal, ou WEAPON_LAYOUT_*)
    .word 0, 120
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

    ; Pedra no chao (Cam_X = 0): Single-tile -> Tile_ID = $6D, Tile_Size = 1
    .word 0, 220
    .byte 200, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $0E, $01

     .word 0, 600
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_WOOD), $00, $04

    ; Dispara o arrastao de Mini Crabs quando Cam_X = 100, caindo em X = 410!
    .word ($4000 | 100), 410
    .byte 0, 0, 0, 0

    .word 0, 310
    .byte 200, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

    .word 0, 410
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

    .word 0, 510
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $00, $04


    ; Dispara 2 MediumCrabs quicando quando Camera_X >= 150!
    .word ($2000 | 150), 0
    .byte 165, 0, 0, 0

    .word ($2000 | 150), 48
    .byte 195, 0, 0, 0

    .word ($2000 | 150), 0
    .byte 225, 0, 0, 0

    .word ($2000 | 150), 48
    .byte 235, 0, 0, 0


    ; Trava a camera em Cam_X = 200 ate todos os inimigos da onda morrerem!
    .word ($8000 | 200), 0
    .byte 0, 0, 0, 0


    ; Quando o jogador andar ate Cam_X = 120, outra rachadura aparece la na frente em X = 140
    .word 120, 140
    .byte 110, (ENEMY_TYPE_VADER | ENEMY_DROP_COLLECTIBLE), $01, 0  ; Dropa Colecionavel 32x32!


     ; Emboscada dupla em Cam_X = 300
    .word 300, 320
    .byte 140, ENEMY_TYPE_PENNY, $02, 0

    .word 300, 360
    .byte 105, ENEMY_TYPE_RAPA, $03, 90

    ; Trava a camera em Cam_X = 300 ate todos os inimigos da onda morrerem!
    .word ($8000 | 300), 0
    .byte 0, 0, 0, 0


    ; Quando o jogador andar ate Cam_X = 500, rachaduras aparecem
    .word 500, 550
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    .word 500, 560
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    .word 500, 570
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    .word 500, 580
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    ; Fim da fase
    .word $FFFF


.export Stage2_Script
Stage2_Script:
    ; Fase 2 (Anoitecer): Ja comeca com dois inimigos brotando!
    .word 0, 160
    .byte 120, ENEMY_TYPE_VADER, $00, 0


    .word 0, 210
    .byte 145, ENEMY_TYPE_RAPA, $01, 60

    ; Arma logo no inicio (Cam_X = 0) em X = 120, Y = 150:
    .word 0, 120
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

    ; Pedra no chao (Cam_X = 0)
    .word 0, 220
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $0E, $01

     .word 0, 210
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_WOOD), $00, $04


    .word 0, 310
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

    .word 0, 410
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

    .word 0, 510
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $00, $04



    .word 150, 380
    .byte 115, ENEMY_TYPE_DENGUE, $02, 0



    .word $FFFF


Stage_Scripts_Table:
    .word .loword(Tutorial_Script)
    .word .loword(Stage1_Script)
    .word .loword(Stage2_Script)

; Cores do céu (Índice $00 da CGRAM em RGB555) por fase:

Stage_Sky_Colors_Table:
    .word $651F                         ; 0: Tutorial - Rosa vibrante
    .word $7E90                         ; 1: Fase 1   - Azul claro padrão
    .word $2406                         ; 2: Fase 2   - Azul-arroxeado escuro (Anoitecer)





.segment "CODE"



.proc UpdateStageDirector
        ; =====================================================================
        ; 0. SE A CAMERA ESTA TRAVADA, VERIFICA SE OS INIMIGOS MORRERAM
        ; =====================================================================
        rep #$20
        .a16
        lda Camera_Lock_X
        cmp #$FFFF
        beq @ReadScript                 ; Camera livre -> le o script normalmente

        LDX #0
@CheckWaveDeadLoop:
        cpx #(STAGE_ENEMY_POOL_COUNT * 2)
        bcs @WaveCleared

        lda a:Enemy_AI_Pool, x
        tay
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_CRATE
        beq @NextWaveSlot               ; Ignora caixas na trava de câmera!

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @StillLocked16

@NextWaveSlot:
        rep #$20
        .a16
        inx
        inx
        bra @CheckWaveDeadLoop

@WaveCleared:
        lda #$FFFF
        sta Camera_Lock_X
        sep #$20
        .a8

        stz Go_Quote_Mode               ; <-- Garante que o GO! fale "GIMME, GIMME MORE!" (ID 0)
        
        lda #180
        sta Go_Sign_Timer
        lda #1
        sta Go_Sign_Dirty

@StillLocked16:
        sep #$20
        .a8
        rts


        ; =====================================================================
        ; 1. LE O PROXIMO EVENTO DO ROTEIRO DA FASE
        ; =====================================================================
@ReadScript:
        ldy Stage_Script_Ptr
        
        rep #$20
        .a16
        lda a:0, y
        cmp #$FFFF                      ; Fim da tabela?
        bne @CheckLockEvent
        jmp @Done16

@CheckLockEvent:
        BIT #$8000                      ; Bit 15 ligado = Evento de trava de camera
        beq @CheckSwarmEvent

        and #$7FFF                      ; Isola o valor de Cam_X (0..32767)
        cmp Camera_X                    ; Camera_X >= Cam_X da trava?
        beq @ActivateLock
        bcc @ActivateLock
        jmp @Done16

@ActivateLock:
        sta Camera_Lock_X               ; Trava o avanco maximo da camera!
        jmp @AdvanceScript

@CheckSwarmEvent:
        bit #$4000                      ; Bit 14 ligado = Evento de arrastao de Mini Crabs!
        beq @CheckMediumCrabEvent

        and #$3FFF                      ; Isola o Trigger_Cam_X (0..16383)
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @ActivateSwarm
        bcc @ActivateSwarm
        jmp @Done16

@ActivateSwarm:
        lda a:2, y                      ; Le Spawn_World_X (onde a faixa comeca no mundo)
        phy
        jsr TriggerMiniCrabSwarm
        ply
        jmp @AdvanceScript

@CheckMediumCrabEvent:
        bit #$2000                      ; Bit 13 ligado = Spawn de MediumCrab!
        beq @CheckBritneyQuoteEvent

        and #$1FFF                      ; Isola o Trigger_Cam_X (0..8191)
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @ActivateMediumCrab
        bcc @ActivateMediumCrab
        jmp @Done16

@ActivateMediumCrab:
        rep #$20
        .a16
        lda a:2, y                      ; Byte 2-3 = Offset X extra alem da borda direita (0, 32, 64...)
        sta z:DP_TEMP_00
        sep #$20
        .a8
        lda a:4, y                      ; Byte 4 = Base_Ground_Y (144..207)
        phy
        jsr SpawnMediumCrab
        ply
        jmp @AdvanceScript

@CheckBritneyQuoteEvent:
        rep #$20
        .a16
        bit #$1000                      ; Bit 12 ligado = Fala da Britney!
        beq @CheckCam

        and #$0FFF                      ; Isola Trigger_Cam_X (0..4095)
        cmp Camera_X
        beq @ActivateBritneyQuote
        bcc @ActivateBritneyQuote
        jmp @Done16

@ActivateBritneyQuote:
        sep #$20
        .a8
        lda a:2, y                      ; Byte 2 = Duração em frames (ex: 240 = 4s)
        sta Go_Sign_Timer
        lda a:4, y                      ; Byte 4 = Quote_ID (QUOTE_TUT_*)
        sta Go_Quote_Mode
        lda #1
        sta Go_Sign_Dirty
        jmp @AdvanceScript

@CheckCam:
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @TriggerEvent
        bcc @TriggerEvent
        jmp @Done16                     ; Ainda nao chegou no ponto X da camera


@TriggerEvent:

        sep #$20
        .a8
        ; Verifica Bit 7 do Byte 5: 0 = Inimigo, 1 = Arma (SPAWN_KIND_WEAPON)
        lda a:5, y
        bit #SPAWN_KIND_WEAPON
        beq @Continue2
        jmp @SpawnWeapon

@Continue2:
        ; --- CAMINHO A: SPAWN DE INIMIGO ---
        ldx #0
@FindEnemySlotLoop:
        cpx #(STAGE_ENEMY_POOL_COUNT * 2)
        bcc @Continue
        jmp @Done16                     ; Aguarda um slot morrer sem descartar o evento do script!

@Continue:
        rep #$20
        .a16
        lda a:Enemy_AI_Pool, x
        sta z:DP_TEMP_00                ; Salva ponteiro do slot candidato
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_00
        lda a:MeleeCrabStruct::State, x
        cmp #STATE_DEAD
        beq @EnemySlotReady
        plx

        inx
        inx
        bra @FindEnemySlotLoop

@EnemySlotReady:
        plx                             ; Limpa indice do loop da pilha
        ldx z:DP_TEMP_00                ; Restaura o ponteiro do slot livre em X


@EnemySlotFound:
        rep #$20
        .a16
        lda a:2, y                      ; Spawn_World_X
        sta a:MeleeCrabStruct::X_Pos, x
        sep #$20
        .a8

        lda a:4, y                      ; Spawn_World_Y
        sta a:MeleeCrabStruct::Y_Pos, x

        LDA a:5, y                      ; Enemy_Type
        AND #<(~ENEMY_DROP_MASK)
        sta a:MeleeCrabStruct::Enemy_Type, x

        LDA a:6, y                      ; Attack_Sector
        sta a:MeleeCrabStruct::Attack_Sector, x

        ; Verifica se o Byte 7 e Collectible_ID ou Spawn_Delay
        lda a:5, y
        and #ENEMY_DROP_MASK
        cmp #ENEMY_DROP_COLLECTIBLE
        beq @IsCollectibleDrop

        lda a:7, y                      ; Spawn_Delay normal
        sta a:MeleeCrabStruct::Spawn_Delay, x
        bra @InitEnemyStats

@IsCollectibleDrop:
        stz a:MeleeCrabStruct::Spawn_Delay, x

@InitEnemyStats:
        phy
        jsr SetupPreSpawnMeleeStats
        ply


        ; Se for ENEMY_TYPE_CRATE, nasce imediatamente em pé (sem PreSpawn) com 1 HP
        lda a:MeleeCrabStruct::Enemy_Type, x
        cmp #ENEMY_TYPE_CRATE
        bne @CheckDropConfig
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, x
        lda #1
        sta a:MeleeCrabStruct::HP, x
        sta a:MeleeCrabStruct::Max_HP, x
        sta a:MeleeCrabStruct::Facing, x
        lda #0
        sta a:MeleeCrabStruct::Dying_Timer, x
        sta a:MeleeCrabStruct::Dying_Anim_Frame, x

@CheckDropConfig:
        ; Configura Drop_Type e Collectible_ID
        lda a:5, y
        and #ENEMY_DROP_MASK
        beq @AdvanceScript
        cmp #ENEMY_DROP_POWERUP
        beq @SetDropPowerUp
        cmp #ENEMY_DROP_SUPER
        beq @SetDropSuper

        lda #DROP_TYPE_COLLECTIBLE
        sta a:MeleeCrabStruct::Drop_Type, x
        lda a:7, y                      ; ID do colecionavel (0..8)
        sta a:MeleeCrabStruct::Collectible_ID, x
        bra @AdvanceScript


@SetDropPowerUp:
        lda #DROP_TYPE_POWERUP
        sta a:MeleeCrabStruct::Drop_Type, x
        bra @AdvanceScript

@SetDropSuper:
        lda #DROP_TYPE_SUPER
        sta a:MeleeCrabStruct::Drop_Type, x
        bra @AdvanceScript



        ; =====================================================================
        ; CAMINHO B: SPAWN DE ARMA (WeaponA..WeaponD)
        ; =====================================================================
@SpawnWeapon:
        ldx #0
@FindWeaponSlotLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @AdvanceScript              ; Todos os 5 slots ocupados

        rep #$20
        .a16
        lda a:Weapon_Pool, x
        sta z:DP_TEMP_00                ; Salva ponteiro do slot candidato
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_00
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_INACTIVE
        beq @WeaponSlotReady
        plx

        inx
        inx
        bra @FindWeaponSlotLoop

@WeaponSlotReady:
        plx                             ; Limpa indice do loop da pilha
        LDX z:DP_TEMP_00                ; RESTAURA O PONTEIRO DA ARMA EM X!


@WeaponSlotFound:

        rep #$20
        .a16
        lda a:2, y                      ; Spawn_World_X
        sta a:WeaponStruct::X_Pos, x
        sep #$20
        .a8

        lda a:4, y                      ; Spawn_World_Y
        sta a:WeaponStruct::Y_Pos, x

        lda a:5, y                      ; Extrai Weapon_ID removendo o Bit 7 (SPAWN_KIND_WEAPON)
        and #$7F
        sta a:WeaponStruct::Weapon_ID, x

        lda a:6, y                      ; Byte 6 = Tile_ID
        sta a:WeaponStruct::Tile_ID, x

        lda a:7, y                      ; Byte 7 = Tile_Size / WEAPON_LAYOUT_*
        sta a:WeaponStruct::Tile_Size, x

        phy                             ; Salva ponteiro do Stage_Script
        txy                             ; Y = Ponteiro do slot (WeaponA..WeaponD)
        jsr SetupWeaponStats
        ply                             ; Restaura ponteiro do Stage_Script


@AdvanceScript:
        ; Avanca Stage_Script_Ptr em 8 bytes para o proximo evento da fase
        rep #$20
        .a16
        lda Stage_Script_Ptr
        clc
        adc #8
        sta Stage_Script_Ptr
@Done16:
        sep #$20
        .a8
        rts
.endproc