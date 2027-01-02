.p816
.smart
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
.export Stage1_Boss_Script
.export Stage2_Boss_Script


.import  Camera_X, Stage_Script_Ptr
.import  Enemy_AI_Pool
.import  SetupWeaponStats
.import  TriggerMiniCrabSwarm
.import  Camera_Lock_X, Go_Sign_Timer, Go_Sign_Dirty, Go_Quote_Mode
.import StartBossArenaTransition


.segment "RODATA"




Stage1_Boss_Script:
    ; Fala de entrada do Chefe no inicio da Boate (Cam_X = 0, duracao = 180 frames):
    .word ($1000 | 0), 180
    .byte QUOTE_BOSS_INTRO, 0, 0, 0

    ; Arma logo no inicio (Cam_X = 0) em X = 220, Y = 150:
    ; Byte 5 = SPAWN_KIND_WEAPON | WEAPON_ID_*
    ; Byte 6 = Tile_ID ($6D = Pedra, $06 = Pau/Pistola/Corrente, $0E = Martelo)
    ; Byte 7 = Tile_Size / Layout ($01 = 1x1/2x2, $04 = 1x4 horizontal, ou WEAPON_LAYOUT_*)

    .word 0, 220
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01
    
    ; Trava o diretor no script do chefe (aguarda fim manual / vitoria)
    .word $FFFF


Stage2_Boss_Script:
    ; Fala de entrada do Chefe da Fase 2 no inicio da Boate (Cam_X = 0, duracao = 180 frames):
    .word ($1000 | 0), 180
    .byte QUOTE_BOSS2_INTRO, 0, 0, 0

    .word 0, 220
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04
.word 0, 220
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01
   

    ; Trava o diretor no script do chefe (aguarda fim manual / vitoria)
    .word $FFFF


Tutorial_Script:
    ; --- BLOCO 1 (Cam_X = 0): Armas iniciais + VaderCrab (dropa Power-Up) ---
    .word 0, 110
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

     ; No BLOCO 1 (Cam_X = 0): Ensina andar, atacar e pegar armas
    .word ($1000 | 0), 240
    .byte QUOTE_TUT_MOVE_ATK, 0, 0, 0

    .word 0, 160
    .byte 155, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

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
    .byte 145, (SPAWN_KIND_WEAPON | WEAPON_ID_WOOD), $00, $04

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

;     ; Dispara o arrastao de Mini Crabs quando Cam_X = 100, caindo em X = 410!
;     .word ($4000 | 100), 410
;     .byte 0, 0, 0, 0

;     .word 0, 310
;     .byte 200, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

;     .word 0, 410
;     .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

;     .word 0, 510
;     .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $00, $04


;     ; Dispara 2 MediumCrabs quicando quando Camera_X >= 150!
;     .word ($2000 | 150), 0
;     .byte 165, 0, 0, 0

;     .word ($2000 | 150), 48
;     .byte 195, 0, 0, 0

;     .word ($2000 | 150), 0
;     .byte 225, 0, 0, 0

;     .word ($2000 | 150), 48
;     .byte 235, 0, 0, 0


;     ; Trava a camera em Cam_X = 200 ate todos os inimigos da onda morrerem!
;     .word ($8000 | 200), 0
;     .byte 0, 0, 0, 0


;     ; Quando o jogador andar ate Cam_X = 120, outra rachadura aparece la na frente em X = 140
;     .word 120, 140
;     .byte 110, (ENEMY_TYPE_VADER | ENEMY_DROP_COLLECTIBLE), $01, 0  ; Dropa Colecionavel 32x32!


;      ; Emboscada dupla em Cam_X = 300
;     .word 300, 320
;     .byte 140, ENEMY_TYPE_PENNY, $02, 0

;     .word 300, 360
;     .byte 105, ENEMY_TYPE_RAPA, $03, 90

;     ; Trava a camera em Cam_X = 300 ate todos os inimigos da onda morrerem!
;     .word ($8000 | 300), 0
;     .byte 0, 0, 0, 0


;     ; Quando o jogador andar ate Cam_X = 500, rachaduras aparecem
;     .word 500, 550
;     .byte 110, ENEMY_TYPE_VADER, $01, 0

;     .word 500, 560
;     .byte 110, ENEMY_TYPE_VADER, $01, 0

;     .word 500, 570
;     .byte 110, ENEMY_TYPE_VADER, $01, 0

    .word 500, 580
    .byte 110, ENEMY_TYPE_VADER, $01, 0

        ; Trava a última onda da rua em Cam_X = 500
        .word ($8000 | 500), 0
        .byte 0, 0, 0, 0

        ; Assim que todos morrerem, inicia Fade-Out para a Arena 1.5 (Boate)!
        .word ($0800 | 700), 0
        .byte 0, 0, 0, 0



    ; Fim da fase
    .word $FFFF




Stage1_5_Direct_Script:
    ; Dispara imediatamente no Camera_X = 0 a transição para a Boate (Stage1_Boss_Script)
    .word ($0800 | 0), 0
    .byte 0, 0, 0, 0
    .word $FFFF



.export Stage2_Script
Stage2_Script:

    .word 0, 410
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

    .word 150, 380
    .byte 115, ENEMY_TYPE_DENGUE, $02, 0

    ; Inicia Fade-Out para a Arena 2.5 (Boate) ao chegar em Cam_X = 450:
    .word ($0800 | 450), 0
    .byte 0, 0, 0, 0

    .word $FFFF


; =============================================================================
; SCRIPT DA FASE 4: CAVERNA (Estrutura Base de Teste)
; =============================================================================
Stage4_Script:
    ; --- BLOCO 1 (Cam_X = 0): Armas iniciais + 2 VaderCrabs na entrada da caverna ---
    .word 0, 120
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

    .word 0, 220
    .byte 135, (ENEMY_TYPE_VADER | ENEMY_DROP_POWERUP), $00, 0

    .word 0, 250
    .byte 170, ENEMY_TYPE_VADER, $01, 20

    .word ($8000 | 80), 0
    .byte 0, 0, 0, 0

    ; --- BLOCO 2 (Cam_X = 220): DengueCrab + RapaNuiCrab ---
    .word 220, 440
    .byte 130, ENEMY_TYPE_DENGUE, $02, 0

    .word 220, 470
    .byte 165, ENEMY_TYPE_RAPA, $03, 30

    .word ($8000 | 260), 0
    .byte 0, 0, 0, 0

    ; Fim do trecho de teste da Fase 4
    .word $FFFF


Stage_Scripts_Table:
        .word Tutorial_Script       ; 0: STAGE_TUTORIAL
        .word Stage1_Script         ; 1: STAGE_1
        .word Stage1_5_Direct_Script ; 2: STAGE_1_5
        .word Stage2_Script         ; 3: STAGE_2
        .word Stage1_Script         ; 4: STAGE_3 (SkyArena não usa, placeholder seguro)
        .word Stage4_Script         ; 5: STAGE_4 (Caverna)




; Cores do céu (Índice $00 da CGRAM em RGB555) por fase:
; =============================================================================
; CORES DO CÉU POR FASE (BGR555)
; =============================================================================
Stage_Sky_Colors_Table:
        .word $7E10     ; 0: Tutorial (Céu azul claro)
        .word $7E10     ; 1: Fase 1   (Céu azul claro)
        .word $2C61     ; 2: Fase 1.5 (Céu noturno azul escuro)
        .word $7E10     ; 3: Fase 2   (Céu azul claro)
        .word $0000     ; 4: Fase 3   (SkyArena - não usado)
        .word $2462     ; 5: Fase 4   (Caverna profunda - azul-ardósia escuro)



.segment "CODE"

; =============================================================================
;   UpdateStageDirector - Orquestrador enxuto do roteiro da fase
; =============================================================================
.proc UpdateStageDirector
        ; 1. Se a câmera está travada em onda, verifica se acabou
        rep #$20
        .a16
        lda Camera_Lock_X
        cmp #$FFFF
        beq @ReadNextEvent
        sep #$20
        .a8
        jsr CheckCameraLock
        rts

@ReadNextEvent:
        rep #$20
        .a16
        ldy Stage_Script_Ptr
        lda a:0, y
        cmp #$FFFF                      ; Fim do script da fase?
        beq @Exit16

        ; 2. Verifica se é um evento especial (Bits 15..12 ligados)
        BIT #$F800
        beq @NormalSpawnEvent

        jsr ProcessSpecialEvent
        bcs @AdvanceScript              ; Carry Set = executou evento -> avança 8 bytes
        bra @Exit16

        ; 3. Evento padrão (Spawn de Inimigo ou Arma)
@NormalSpawnEvent:
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @DoSpawn
        bcc @DoSpawn
        bra @Exit16

@DoSpawn:
        sep #$20
        .a8
        lda a:5, y
        bit #SPAWN_KIND_WEAPON
        bne @TryWeapon
        jsr SpawnEnemyFromScript
        bra @CheckAdvance

@TryWeapon:
        jsr SpawnWeaponFromScript

@CheckAdvance:
        bcc @Exit8                      ; Sem slot livre -> tenta de novo no próximo frame

@AdvanceScript:
        rep #$20
        .a16
        lda Stage_Script_Ptr
        clc
        adc #8
        sta Stage_Script_Ptr
@Exit16:
        sep #$20
        .a8
@Exit8:
        rts
.endproc

; =============================================================================
;   CheckCameraLock - Verifica se todos os inimigos da onda morreram
; =============================================================================
.proc CheckCameraLock
        rep #$20
        .a16
        ldx #0
@Loop:
        cpx #(ENEMY_POOL_COUNT * 2)
        bcs @WaveCleared

        lda a:Enemy_AI_Pool, x
        tay
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_CRATE
        beq @NextSlot                   ; Ignora pirâmide de caixas

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @StillLocked

@NextSlot:
        rep #$20
        .a16
        inx
        inx
        bra @Loop

@WaveCleared:
        lda #$FFFF
        sta Camera_Lock_X
        sep #$20
        .a8
        stz Go_Quote_Mode
        lda #180
        sta Go_Sign_Timer
        lda #1
        sta Go_Sign_Dirty

@StillLocked:
        sep #$20
        .a8
        rts
.endproc

; =============================================================================
;   ProcessSpecialEvent - Valida Trigger_Cam_X e despacha bits 15..12
;   Entrada: A (16-bit) = Word 0 do script, Y = Stage_Script_Ptr
;   Saída:   Carry Set = disparou evento, Carry Clear = aguardando câmera
; =============================================================================
.proc ProcessSpecialEvent
        .a16
        sta z:DP_TEMP_00                ; Guarda word original com flags
        AND #$07FF                      ; Isola Trigger_Cam_X (0..2047, limpando bits $F800!)
        cmp Camera_X
        beq @Ready
        bcc @Ready
        clc
        rts

@Ready:
     LDA z:DP_TEMP_00
     bit #$8000
     bne @EvLock
     bit #$4000
     bne @EvSwarm
     bit #$2000
     bne @EvMedium
     bit #$1000
     bne @EvQuote
     ; Bit $0800: Inicia Transição para Arena do Chefe (Fade-Out -> Boate -> Fade-In)
     sep #$20
     .a8
     jsr StartBossArenaTransition
     sec
     rts

@EvQuote:
        ; Só sobrou bit $1000 (Britney Quote)
        sep #$20
        .a8
        lda a:2, y
        sta Go_Sign_Timer
        lda a:4, y
        sta Go_Quote_Mode
        lda #1
        sta Go_Sign_Dirty
        sec
        rts

@EvLock:
        rep #$20
        .a16
        and #$7FFF
        sta Camera_Lock_X
        sep #$20
        .a8
        sec
        rts

@EvSwarm:
        lda a:2, y
        phy
        jsr TriggerMiniCrabSwarm
        ply
        sep #$20
        .a8
        sec
        rts

@EvMedium:
        lda a:2, y
        sta z:DP_TEMP_00
        sep #$20
        .a8
        lda a:4, y
        phy
        jsr SpawnMediumCrab
        ply
        sec
        rts
.endproc

; =============================================================================
;   SpawnEnemyFromScript - Busca slot livre e inicializa inimigo ou caixa
;   Entrada: Y = Stage_Script_Ptr | Saída: Carry Set = spawnou, Clear = cheio
; =============================================================================
.proc SpawnEnemyFromScript
        .a8
        ldx #0
@FindLoop:
        cpx #(ENEMY_POOL_COUNT * 2)
        bcc @CheckSlot
        clc
        rts

@CheckSlot:
        rep #$20
        .a16
        lda a:Enemy_AI_Pool, x
        sta z:DP_TEMP_00
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_00
        lda a:MeleeCrabStruct::State, x
        cmp #STATE_DEAD
        beq @SlotFound
        plx
        inx
        inx
        bra @FindLoop

@SlotFound:
        plx
        ldx z:DP_TEMP_00

        rep #$20
        .a16
        lda a:2, y
        sta a:MeleeCrabStruct::X_Pos, x
        sep #$20
        .a8

        lda a:4, y
        sta a:MeleeCrabStruct::Y_Pos, x

        lda a:5, y
        and #<(~ENEMY_DROP_MASK)
        sta a:MeleeCrabStruct::Enemy_Type, x

        lda a:6, y
        sta a:MeleeCrabStruct::Attack_Sector, x

        ; Spawn_Delay (0 se for drop de colecionável)
        lda a:5, y
        and #ENEMY_DROP_MASK
        cmp #ENEMY_DROP_COLLECTIBLE
        beq @ZeroDelay
        lda a:7, y
        sta a:MeleeCrabStruct::Spawn_Delay, x
        bra @InitStats
@ZeroDelay:
        stz a:MeleeCrabStruct::Spawn_Delay, x

@InitStats:
        phy
        jsr SetupPreSpawnMeleeStats
        ply

        ; Setup especial para Pirâmide de Caixas
        lda a:MeleeCrabStruct::Enemy_Type, x
        cmp #ENEMY_TYPE_CRATE
        bne @ConfigDrops
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, x
        lda #1
        sta a:MeleeCrabStruct::HP, x
        sta a:MeleeCrabStruct::Max_HP, x
        sta a:MeleeCrabStruct::Facing, x
        stz a:MeleeCrabStruct::Dying_Timer, x
        stz a:MeleeCrabStruct::Dying_Anim_Frame, x

@ConfigDrops:
        lda a:5, y
        and #ENEMY_DROP_MASK
        beq @Done
        cmp #ENEMY_DROP_POWERUP
        beq @DropHP
        cmp #ENEMY_DROP_SUPER
        beq @DropSuper

        lda #DROP_TYPE_COLLECTIBLE
        sta a:MeleeCrabStruct::Drop_Type, x
        lda a:7, y
        sta a:MeleeCrabStruct::Collectible_ID, x
        bra @Done

@DropHP:
        lda #DROP_TYPE_POWERUP
        sta a:MeleeCrabStruct::Drop_Type, x
        bra @Done

@DropSuper:
        lda #DROP_TYPE_SUPER
        sta a:MeleeCrabStruct::Drop_Type, x

@Done:
        sec
        rts
.endproc

; =============================================================================
;   SpawnWeaponFromScript - Busca slot livre e inicializa arma no chão
;   Entrada: Y = Stage_Script_Ptr | Saída: Carry Set = spawnou (ou pool cheio)
; =============================================================================
.proc SpawnWeaponFromScript
        .a8
        ldx #0
@FindLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @Done                       ; Pool cheio -> descarta e avança script

        rep #$20
        .a16
        lda a:Weapon_Pool, x
        sta z:DP_TEMP_00
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_00
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_INACTIVE
        beq @SlotFound
        plx
        inx
        inx
        bra @FindLoop

@SlotFound:
        plx
        ldx z:DP_TEMP_00

        rep #$20
        .a16
        lda a:2, y
        sta a:WeaponStruct::X_Pos, x
        sep #$20
        .a8

        lda a:4, y
        sta a:WeaponStruct::Y_Pos, x

        lda a:5, y
        and #$7F
        sta a:WeaponStruct::Weapon_ID, x

        lda a:6, y
        sta a:WeaponStruct::Tile_ID, x

        lda a:7, y
        sta a:WeaponStruct::Tile_Size, x

        phy
        txy
        jsr SetupWeaponStats
        ply

@Done:
        sec
        rts
.endproc