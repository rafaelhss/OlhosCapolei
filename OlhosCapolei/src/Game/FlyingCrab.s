; -----------------------------------------------------------------------------
;   File: FlyingCrab.s
;   Description: Aerial Edge-to-Edge Patrol & Center-Street Missile Attack
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

.import     Camera_X
.import     FrameCounter
.import     EnemyBullet_Pool
.import     UpdateDyingState
.import     UpdatePreSpawnState
.import     UpdateWalkAnimation

.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"

FLYING_TARGET_Y         = 30    ; Altitude alvo no céu onde ele estabiliza o voo
FLYING_TAKEOFF_SPEED    = 2     ; Velocidade de subida na decolagem (px/frame)
FLYING_SPEED_X          = 2     ; Velocidade horizontal entre as bordas da tela
FLYING_LEFT_MARGIN      = 16    ; Posição X relativa à câmera na borda esquerda
FLYING_RIGHT_MARGIN     = 192   ; Posição X relativa à câmera na borda direita (256 - 48 - 16)
FLYING_PREPARE_TIME     = 30    ; Frames preparando o disparo na borda (0.5s)
STREET_CENTER_Y         = 136   ; Meio vertical da rua (entre 96 e 159)

.segment "CODE"

; =============================================================================
;   MoveFlyingCrab
;   Entrada: Ponteiro da struct em 3,s
; =============================================================================
.proc MoveFlyingCrab
        rep #$20
        .a16
        lda 3,s
        tay                             ; Y = Ponteiro para MeleeCrabStruct
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @CheckDying
        rts

@CheckDying:
        cmp #STATE_DYING
        bne @CheckPreSpawn
        jsr UpdateDyingState
        rts

@CheckPreSpawn:
        cmp #STATE_PRE_SPAWN
        bne @CheckSpawning
        jsr UpdatePreSpawnState
        rts

@CheckSpawning:
        cmp #STATE_SPAWNING
        bne @ProcessFlying
        jsr @TakeOffToSky
        jsr @UpdateAerialHurtbox
        rts

@ProcessFlying:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_PREPARING
        bne @StateWalking
        jmp @StatePreparing

@StateWalking:
        ; --- ESTADO WALKING: Voa de uma borda da tela até a outra ---
        jsr @HoverVertical
        jsr UpdateWalkAnimation

        ; Base_Ground_Y guarda o lado alvo (0 = indo p/ esquerda, 1 = indo p/ direita)
        lda a:MeleeCrabStruct::Base_Ground_Y, y
        bne @FlyToRightEdge

@FlyToLeftEdge:
        lda #0                          ; Olha para a esquerda enquanto voa para lá
        sta a:MeleeCrabStruct::Facing, y

        rep #$20
        .a16
        lda Camera_X
        clc
        adc #FLYING_LEFT_MARGIN
        sta z:DP_TEMP_06_WORD           ; Alvo = Camera_X + 16

        lda a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_06_WORD
        bcc @ReachedLeftEdge
        beq @ReachedLeftEdge

        sec
        sbc #FLYING_SPEED_X
        bcs @SaveLeftX
        lda #0
@SaveLeftX:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        bra @UpdateAerialHurtbox

@ReachedLeftEdge:
        lda z:DP_TEMP_06_WORD
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #1                          ; Vira para o centro/direita para atirar
        sta a:MeleeCrabStruct::Facing, y
        bra @EnterPrepareState

@FlyToRightEdge:
        lda #1                          ; Olha para a direita enquanto voa para lá
        sta a:MeleeCrabStruct::Facing, y

        rep #$20
        .a16
        lda Camera_X
        clc
        adc #FLYING_RIGHT_MARGIN
        sta z:DP_TEMP_06_WORD           ; Alvo = Camera_X + 192

        lda a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_06_WORD
        bcs @ReachedRightEdge

        clc
        adc #FLYING_SPEED_X
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        bra @UpdateAerialHurtbox

@ReachedRightEdge:
        lda z:DP_TEMP_06_WORD
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #0                          ; Vira para o centro/esquerda para atirar
        sta a:MeleeCrabStruct::Facing, y

@EnterPrepareState:
        lda #STATE_PREPARING
        sta a:MeleeCrabStruct::State, y
        lda #FLYING_PREPARE_TIME
        sta a:MeleeCrabStruct::Preparing_Timer, y
        lda #1
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        bra @UpdateAerialHurtbox

@StatePreparing:
        lda a:MeleeCrabStruct::Preparing_Timer, y
        beq @FireAtStreetCenter
        dec a
        sta a:MeleeCrabStruct::Preparing_Timer, y
        bra @UpdateAerialHurtbox

@FireAtStreetCenter:
        jsr FireMissileAtStreetCenter

        ; Inverte o lado para a próxima viagem (0 <-> 1)
        lda a:MeleeCrabStruct::Base_Ground_Y, y
        eor #$01
        sta a:MeleeCrabStruct::Base_Ground_Y, y

        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y

@UpdateAerialHurtbox:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sta a:MeleeCrabStruct::Hurtbox_X1, y
        clc
        adc #48
        sta a:MeleeCrabStruct::Hurtbox_X2, y
        sep #$20
        .a8

        lda a:MeleeCrabStruct::Y_Pos, y
        sta a:MeleeCrabStruct::Hurtbox_Y1, y
        clc
        adc #64
        sta a:MeleeCrabStruct::Hurtbox_Y2, y
        rts

; -----------------------------------------------------------------------------
; Decolagem: sobe do chão (Y do spawn) até Y = 30 e inicia indo p/ esquerda
; -----------------------------------------------------------------------------
@TakeOffToSky:
        jsr UpdateWalkAnimation

        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc #FLYING_TAKEOFF_SPEED
        cmp #FLYING_TARGET_Y
        bcc @ReachedSky
        beq @ReachedSky

        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@ReachedSky:
        lda #FLYING_TARGET_Y
        sta a:MeleeCrabStruct::Y_Pos, y
        lda #0                          ; Primeiro destino: borda esquerda da tela
        sta a:MeleeCrabStruct::Base_Ground_Y, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        rts

; -----------------------------------------------------------------------------
; Flutuação vertical leve (+/- 3px) enquanto voa entre as bordas
; -----------------------------------------------------------------------------
@HoverVertical:
        lda FrameCounter
        and #$03
        bne @HoverDone

        lda FrameCounter
        and #$20
        bne @HoverUp
        lda a:MeleeCrabStruct::Y_Pos, y
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts
@HoverUp:
        lda a:MeleeCrabStruct::Y_Pos, y
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
@HoverDone:
        rts
.endproc

; =============================================================================
;   FireMissileAtStreetCenter
;   Dispara o míssil da borda direto para o meio da rua (Camera_X + 128, Y = 136)
;   Entrada: Y = Ponteiro para MeleeCrabStruct
; =============================================================================
.proc FireMissileAtStreetCenter
        ldx #0
@FindFreeSlot:
        cpx #(ENEMY_BULLET_POOL_COUNT * 2)
        bcs @NoSlotAvailable

        rep #$20
        .a16
        lda f:EnemyBullet_Pool, x
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_06_WORD
        lda a:EnemyBulletStruct::Active, x
        beq @SpawnMissile
        plx
        inx
        inx
        bra @FindFreeSlot

@NoSlotAvailable:
        rts

@SpawnMissile:
        plx
        ldx z:DP_TEMP_06_WORD           ; X = EnemyBulletStruct | Y = FlyingCrab

        lda #ENEMY_BULLET_MISSILE       ; Active = 2 (linha reta sem ondular)
        sta a:EnemyBulletStruct::Active, x

        ; Posição inicial X e Y do disparo
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #20
        sta a:EnemyBulletStruct::X_Pos, x
        sep #$20
        .a8

        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #24
        sta a:EnemyBulletStruct::Y_Pos, x

        ; Vetor diagonal exato da borda até o meio da rua:
        ; Start_Y ≈ 54 -> Target_Y = 136 (dY = +82px) -> Speed_Y = +3 px/frame (~27 frames)
        ; Start_X ≈ Camera+36 ou Camera+212 -> Target_X = Camera+128 (dX ≈ ±92px) -> Speed_X = ±3 px/frame
        lda #3
        sta a:EnemyBulletStruct::Speed_Y, x

        lda a:MeleeCrabStruct::Facing, y
        bne @ShootToCenterFromLeft

@ShootToCenterFromRight:
        lda #<(-3)
        sta a:EnemyBulletStruct::Speed_X, x
        bra @FinishMissile

@ShootToCenterFromLeft:
        lda #3
        sta a:EnemyBulletStruct::Speed_X, x

@FinishMissile:
        lda #90
        sta a:EnemyBulletStruct::Life_Timer, x
        rts
.endproc
