.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.INCLUDE "Util.inc"
.include "Init.inc"

.INCLUDE "Weapon2.inc"




.import  Camera_X, Stage_Script_Ptr, Stage_Script_Idx
.import  VaderCrab, DengueCrab, RapaNuiCrab, PennyCrab
.import  SetupWeaponStats
.import Camera_Lock_X, Go_Sign_Timer, Go_Sign_Dirty
.import TriggerMiniCrabSwarm



.segment "RODATA"
STAGE_ENEMY_POOL_COUNT = 4
Stage_Enemy_Pool:
        .word .loword(VaderCrab)
        .word .loword(DengueCrab)
        .word .loword(RapaNuiCrab)
        .word .loword(PennyCrab)


; Formato de cada evento (8 bytes):
; .word Trigger_Cam_X  (Quando Camera_X chegar aqui, a rachadura aparece)
; .word Spawn_World_X  (Posição X no mundo onde o olho brota)
; .byte Spawn_World_Y  (Posição Y no chão: 96..159)
; .byte Enemy_Type     (ENEMY_TYPE_RAPA, VADER ou DENGUE)
; .byte Attack_Sector  (0, 1, 2 ou 3)
; .byte Spawn_Delay    (0 = pula quando o herói chegar perto! >0 = timer em frames)
.export Stage1_Script
Stage1_Script:
    
    ; Assim que o jogo começa (Cam_X = 0), já tem uma rachadura esperando em X = 180!
     .word 0, 180
     .byte 130, (ENEMY_TYPE_DENGUE_FLYING | ENEMY_DROP_SUPER), $00, 0      ; Dropa Power-up ao morrer!

     

    ; Arma logo no início (Cam_X = 0) em X = 120, Y = 150:
    ; Byte 5 = SPAWN_KIND_WEAPON | WEAPON_ID_*
    ; Byte 6 = Tile_ID ($6D = Pedra, $06 = Pau/Pistola/Corrente, $0E = Martelo)
    ; Byte 7 = Tile_Size / Layout ($01 = 1x1/2x2, $04 = 1x4 horizontal, ou WEAPON_LAYOUT_*)
    .word 0, 120
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

    ; Pedra no chão (Cam_X = 0): Single-tile -> Tile_ID = $6D, Tile_Size = 1
    .word 0, 220
    .byte 200, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $0E, $01

     .word 0, 600
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_WOOD), $00, $04

    ; Dispara o arrastão de Mini Crabs quando Cam_X = 180, caindo em X = 210!
    .word ($4000 | 100), 210
    .byte 0, 0, 0, 0

    .word 0, 310
    .byte 200, (SPAWN_KIND_WEAPON | WEAPON_ID_CHAIN), $00, $04

    .word 0, 410
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_PISTOL), $00, $04

    .word 0, 510
    .byte 165, (SPAWN_KIND_WEAPON | WEAPON_ID_HAMMER), $00, $04


 ; Trava a câmera em Cam_X = 300 até todos os inimigos da onda morrerem!
    .word ($8000 | 200), 0
    .byte 0, 0, 0, 0


  ; Quando o jogador andar até Cam_X = 120, outra rachadura aparece lá na frente em X = 350
    .word 120, 140
    .byte 110, (ENEMY_TYPE_VADER | ENEMY_DROP_COLLECTIBLE), $01, 0  ; Dropa Colecionável 32x32!


     ; Emboscada dupla em Cam_X = 300
    .word 300, 320
    .byte 140, ENEMY_TYPE_PENNY, $02, 0

    .word 300, 360
    .byte 105, ENEMY_TYPE_RAPA, $03, 90

    ; Trava a câmera em Cam_X = 300 até todos os inimigos da onda morrerem!
    .word ($8000 | 300), 0
    .byte 0, 0, 0, 0


    ; Quando o jogador andar até Cam_X = 300, outra rachadura aparece lá na frente em X = 350
    .word 500, 550
    .byte 110, ENEMY_TYPE_VADER, $01, 0

   ; Quando o jogador andar até Cam_X = 300, outra rachadura aparece lá na frente em X = 350
    .word 500, 560
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    ; Quando o jogador andar até Cam_X = 300, outra rachadura aparece lá na frente em X = 350
    .word 500, 570
    .byte 110, ENEMY_TYPE_VADER, $01, 0

   ; Quando o jogador andar até Cam_X = 300, outra rachadura aparece lá na frente em X = 350
    .word 500, 580
    .byte 110, ENEMY_TYPE_VADER, $01, 0

    ; Fim da fase
    .word $FFFF


.export Stage2_Script
Stage2_Script:
    ; Fase 2 (Anoitecer): Já começa com dois inimigos brotando!
    .word 0, 160
    .byte 120, ENEMY_TYPE_VADER, $00, 0


    .word 0, 210
    .byte 145, ENEMY_TYPE_RAPA, $01, 60

    ; Arma logo no início (Cam_X = 0) em X = 120, Y = 150:
    ; Byte 5 = SPAWN_KIND_WEAPON | WEAPON_ID_*
    ; Byte 6 = Tile_ID ($6D = Pedra, $06 = Pau/Pistola/Corrente, $0E = Martelo)
    ; Byte 7 = Tile_Size / Layout ($01 = 1x1/2x2, $04 = 1x4 horizontal, ou WEAPON_LAYOUT_*)
    .word 0, 120
    .byte 150, (SPAWN_KIND_WEAPON | WEAPON_ID_ROCK), $6D, $01

    ; Pedra no chão (Cam_X = 0): Single-tile -> Tile_ID = $6D, Tile_Size = 1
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

.export Stage_Scripts_Table
Stage_Scripts_Table:
    .word .loword(Stage1_Script)
    .word .loword(Stage2_Script)

; Paleta da Fase 2 (Anoitecer - 64 bytes igual a Test_BG_Palettes)
; Os primeiros 2 bytes ($00 da CGRAM) definem a cor do céu!
.export Stage2_Sky_Color
Stage2_Sky_Color:
    .word $2406                         ; Azul-arroxeado escuro (Anoitecer)





.segment "CODE"


.export UpdateStageDirector

.proc UpdateStageDirector
        ; =====================================================================
        ; 0. SE A CÂMERA ESTÁ TRAVADA, VERIFICA SE OS 4 INIMIGOS MORRERAM
        ; =====================================================================
        rep #$20
        .a16
        lda Camera_Lock_X
        cmp #$FFFF
        beq @ReadScript                 ; Câmera livre -> lê o script normalmente

        sep #$20
        .a8
        lda VaderCrab + MeleeCrabStruct::State
        cmp #STATE_DEAD
        bne @StillLocked
        lda DengueCrab + MeleeCrabStruct::State
        cmp #STATE_DEAD
        bne @StillLocked
        lda RapaNuiCrab + MeleeCrabStruct::State
        cmp #STATE_DEAD
        bne @StillLocked
        lda PennyCrab + MeleeCrabStruct::State
        cmp #STATE_DEAD
        bne @StillLocked

        ; ONDA LIMPA! Destrava a câmera e liga o "GO GO GO!" por 3 segundos (180 frames)
        rep #$20
        .a16
        lda #$FFFF
        sta Camera_Lock_X
        sep #$20
        .a8

        lda #180
        sta Go_Sign_Timer
        lda #1
        sta Go_Sign_Dirty

@StillLocked:
        rts

        ; =====================================================================
        ; 1. LÊ O PRÓXIMO EVENTO DO ROTEIRO DA FASE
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
        BIT #$8000                      ; Bit 15 ligado = Evento de trava de câmera
        beq @CheckSwarmEvent

        and #$7FFF                      ; Isola o valor de Cam_X (0..32767)
        cmp Camera_X                    ; Camera_X >= Cam_X da trava?
        beq @ActivateLock
        bcc @ActivateLock
        jmp @Done16

@ActivateLock:
        sta Camera_Lock_X               ; Trava o avanço máximo da câmera!
        jmp @AdvanceScript

@CheckSwarmEvent:
        bit #$4000                      ; Bit 14 ligado = Evento de arrastão de Mini Crabs!
        beq @CheckCam

        and #$3FFF                      ; Isola o Trigger_Cam_X (0..16383)
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @ActivateSwarm
        bcc @ActivateSwarm
        jmp @Done16

@ActivateSwarm:
        lda a:2, y                      ; Lê Spawn_World_X (onde a faixa começa no mundo)
        phy
        jsr TriggerMiniCrabSwarm
        ply
        jmp @AdvanceScript


@CheckCam:
        cmp Camera_X                    ; Camera_X >= Trigger_Cam_X?
        beq @TriggerEvent
        bcc @TriggerEvent
        jmp @Done16                     ; Ainda não chegou no ponto X da câmera


@TriggerEvent:

        sep #$20
        .a8
        ; Verifica Bit 7 do Byte 5: 0 = Inimigo, 1 = Arma (SPAWN_KIND_WEAPON)
        lda a:5, y
        bit #SPAWN_KIND_WEAPON
        bne @SpawnWeapon

        ; --- CAMINHO A: SPAWN DE INIMIGO ---
        ldx #0
@FindEnemySlotLoop:
        cpx #(STAGE_ENEMY_POOL_COUNT * 2)
        bcc @Continue
        jmp @Done16                     ; ◄ Aguarda um slot morrer sem descartar o evento do script!

@Continue:
        rep #$20
        .a16
        lda a:Stage_Enemy_Pool, x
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
        plx                             ; Limpa índice do loop da pilha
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

        lda a:6, y                      ; Attack_Sector
        sta a:MeleeCrabStruct::Attack_Sector, x

        lda a:7, y                      ; Spawn_Delay
        sta a:MeleeCrabStruct::Spawn_Delay, x

        phy
        jsr SetupPreSpawnMeleeStats
        ply

        ; Configura Drop_Type e Collectible_ID se o evento tiver flag de drop
        ; Configura Drop_Type e Collectible_ID se o evento tiver flag de drop
        lda a:5, y
        and #ENEMY_DROP_MASK
        beq @AdvanceScript
        cmp #ENEMY_DROP_POWERUP
        beq @SetDropPowerUp
        cmp #ENEMY_DROP_SUPER
        beq @SetDropSuper

        lda #DROP_TYPE_COLLECTIBLE
        sta a:MeleeCrabStruct::Drop_Type, x
        lda a:7, y                      ; Lê o ID (0..8) do Byte 7
        sta a:MeleeCrabStruct::Collectible_ID, x
        stz a:MeleeCrabStruct::Spawn_Delay, x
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
        plx                             ; Limpa índice do loop da pilha (X já é o ponteiro da struct!)
        LDX z:DP_TEMP_00                ; ◄ RESTAURA O PONTEIRO DA ARMA EM X!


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
        ; Avança Stage_Script_Ptr em 8 bytes para o próximo evento da fase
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
