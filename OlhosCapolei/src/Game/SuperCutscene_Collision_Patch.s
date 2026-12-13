; =============================================================================
;   SuperCutscene_Collision_Patch.s
;   Cole estas duas rotinas no seu Collision.s (substituindo ExecuteSuperScreenDamage)
;   e adicione .export StartSuperCutscene + .import Super_Timer, Super_Prev_Rave,
;   Super_BG3_Drawn, Rave_Mode_Active no topo do Collision.s
; =============================================================================

.proc StartSuperCutscene
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz BigHero + BigHeroStruct::Super_Meter
        lda #1
        sta HUD_Dirty_Flag

        lda Rave_Mode_Active
        sta Super_Prev_Rave
        stz Super_BG3_Drawn

        rep #$20
        .a16
        lda #300
        sta Super_Timer
        sep #$20
        .a8

        lda #SFX_IRON_HIT
        jsr PlaySFX

        plp
        rts
.endproc

.proc ExecuteSuperScreenDamage
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda #30
        sta Screen_Shake_Timer

        lda #SFX_IRON_HIT
        jsr PlaySFX

        ldy #0
@ClearSwarmLoop:
        cpy #SWARM_COUNT
        bcs @DamageMainEnemies
        lda #0
        sta MiniCrab_Active, y
        iny
        bra @ClearSwarmLoop

@DamageMainEnemies:
        ldx #0
@SuperEnemyLoop:
        cpx #(ENEMY_POOL_COUNT * 2)
        bcs @DoneSuper

        phx
        rep #$20
        .a16
        lda f:Enemy_AI_Pool, x
        sta z:DP_ENEMY_STRUCT_PTR
        tay
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @NextSuperEnemy

        lda #24
        sta z:DP_TEMP_00
        lda #HERO_SUPER_DAMAGE
        sta z:DP_TEMP_01
        lda #24
        sta z:DP_TEMP_02

        stz z:DP_TEMP_03
        lda BigHero + BigHeroStruct::Facing
        beq @CallHit
        lda #$80
        sta z:DP_TEMP_03

@CallHit:
        jsr ApplyEnemyHit

@NextSuperEnemy:
        plx
        inx
        inx
        bra @SuperEnemyLoop

@DoneSuper:
        plp
        rts
.endproc
