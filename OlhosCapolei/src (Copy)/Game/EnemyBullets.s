; -----------------------------------------------------------------------------
;   File: EnemyBullets.s
;   Description: Gerencia os projéteis dos inimigos (Balão que murcha no ar)
; -----------------------------------------------------------------------------

.export     ResetEnemyBullets
.export     SpawnEnemyBalloon
.export     UpdateAllEnemyBullets
.export     DrawAllEnemyBullets
.export     EnemyBullet_Pool


.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Util.inc"

BALLOON_LIFE_FRAMES = 64        ; Duração total do balão no ar (4 estágios de 16 frames)
BALLOON_SPEED_X     = 2         ; Velocidade horizontal (2 px/frame)

.import EnemyBullet1
.import EnemyBullet2
.import BigHero
.import Camera_X


.segment "RODATA"

EnemyBullet_Pool:
        .word .loword(EnemyBullet1)
        .word .loword(EnemyBullet2)


.segment "CODE"

; =============================================================================
;   ResetEnemyBullets
; =============================================================================
.proc ResetEnemyBullets
        lda #ENEMY_BULLET_INACTIVE
        sta EnemyBullet1 + EnemyBulletStruct::Active
        sta EnemyBullet2 + EnemyBulletStruct::Active
        rts
.endproc

; =============================================================================
;   SpawnEnemyBalloon
;   Entrada: Y = Ponteiro 16-bit para MeleeCrabStruct (ShooterCrab)
; =============================================================================
.proc SpawnEnemyBalloon
        ; Procura um slot livre entre EnemyBullet1 e EnemyBullet2
        lda EnemyBullet1 + EnemyBulletStruct::Active
        beq @UseSlot1

        lda EnemyBullet2 + EnemyBulletStruct::Active
        beq @UseSlot2
        rts                             ; Ambos ocupados: aborta disparo

@UseSlot1:
        ldx #.loword(EnemyBullet1)
        bra @InitBalloon

@UseSlot2:
        ldx #.loword(EnemyBullet2)

@InitBalloon:
        lda #ENEMY_BULLET_ACTIVE
        sta a:EnemyBulletStruct::Active, x

        lda #BALLOON_LIFE_FRAMES
        sta a:EnemyBulletStruct::Life_Timer, x

        ; Y_Pos inicial = Shooter.Y + 12 (altura da mão)
        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #12
        sta a:EnemyBulletStruct::Y_Pos, x

        ; Verifica direção do Shooter (0 = Esquerda, 1 = Direita)
        lda a:MeleeCrabStruct::Facing, y
        bne @SpawnRight

@SpawnLeft:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc #12                         ; Sai na frente do lado esquerdo
        bcs @SaveXLeft
        lda #0
@SaveXLeft:
        sta a:EnemyBulletStruct::X_Pos, x
        sep #$20
        .a8
        lda #<(-BALLOON_SPEED_X)
        sta a:EnemyBulletStruct::Speed_X, x
        bra @CalcSpeedY

@SpawnRight:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #44                         ; Sai exatamente onde estava o balão inflado
        sta a:EnemyBulletStruct::X_Pos, x
        sep #$20
        .a8
        lda #BALLOON_SPEED_X
        sta a:EnemyBulletStruct::Speed_X, x

@CalcSpeedY:
        ; Leve inclinação vertical em direção ao tronco do BigHero (-1, 0 ou +1)
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #16
        sec
        sbc a:EnemyBulletStruct::Y_Pos, x
        beq @ZeroSpeedY
        bmi @NegSpeedY

        cmp #12
        bcc @ZeroSpeedY
        lda #1
        sta a:EnemyBulletStruct::Speed_Y, x
        bra @DoneSpawn

@NegSpeedY:
        eor #$FF
        inc a
        cmp #12
        bcc @ZeroSpeedY
        lda #<(-1)
        sta a:EnemyBulletStruct::Speed_Y, x
        bra @DoneSpawn

@ZeroSpeedY:
        lda #0
        sta a:EnemyBulletStruct::Speed_Y, x

@DoneSpawn:
        jsr UpdateBalloonHitbox
        rts
.endproc

; =============================================================================
;   UpdateAllEnemyBullets
; =============================================================================
.proc UpdateAllEnemyBullets
        ldx #0
@Loop:
        cpx #(ENEMY_BULLET_POOL_COUNT * 2)
        bcs @Done
        phx
        rep #$20
        .a16
        lda a:EnemyBullet_Pool, x
        tax                             
        sep #$20
        .a8
        jsr UpdateSingleBalloon
        plx
        inx
        inx
        bra @Loop
@Done:
        rts
.endproc


.proc UpdateSingleBalloon
        lda a:EnemyBulletStruct::Active, x
        bne @IsActive
        rts

@IsActive:
        ; 1. Decrementa tempo de vida
        lda a:EnemyBulletStruct::Life_Timer, x
        sec
        sbc #1
        sta a:EnemyBulletStruct::Life_Timer, x
        bne @Continue
        jmp @Deactivate

@Continue:
        ; 2. Movimento Horizontal (16-bit com extensão de sinal)
        lda a:EnemyBulletStruct::Speed_X, x
        rep #$20
        .a16
        and #$00FF
        cmp #$0080
        bcc @PosSpeedX
        ora #$FF00
@PosSpeedX:
        clc
        adc a:EnemyBulletStruct::X_Pos, x
        sta a:EnemyBulletStruct::X_Pos, x

        ; Desativa se sair muito longe da câmera visível
        sec
        sbc Camera_X
        clc
        adc #32
        cmp #(256 + 64)
        sep #$20
        .a8
        bcc @CheckProjectileType
        jmp @Deactivate

@CheckProjectileType:
        ; Se Active == ENEMY_BULLET_MISSILE (2), voa em linha reta até o chão!
        lda a:EnemyBulletStruct::Active, x
        cmp #ENEMY_BULLET_MISSILE
        bne @BalloonVerticalWave

@MissileLinearMove:
        lda a:EnemyBulletStruct::Y_Pos, x
        clc
        adc a:EnemyBulletStruct::Speed_Y, x
        sta a:EnemyBulletStruct::Y_Pos, x

        ; Desativa se atingir o limite inferior da rua ou sair da tela
        cmp #(STREET_BOTTOM_Y + 16)
        bcs @Deactivate
        jsr UpdateBalloonHitbox
        rts

@BalloonVerticalWave:
        ; 3. Movimento Vertical do Balão (PennyCrab): mira leve + onda triangular
        lda a:EnemyBulletStruct::Speed_Y, x
        and #$FE
        bne @StepWave
        lda a:EnemyBulletStruct::Speed_Y, x
        ora #(10 << 1)
        sta a:EnemyBulletStruct::Speed_Y, x

@StepWave:
        lda a:EnemyBulletStruct::Life_Timer, x
        and #$03
        bne @CheckWaveDir

        lda a:EnemyBulletStruct::Speed_Y, x
        and #$01
        clc
        adc a:EnemyBulletStruct::Y_Pos, x
        sta a:EnemyBulletStruct::Y_Pos, x

@CheckWaveDir:
        lda a:EnemyBulletStruct::Speed_Y, x
        bmi @WaveGoingDown

@WaveGoingUp:
        dec a:EnemyBulletStruct::Y_Pos, x
        lda a:EnemyBulletStruct::Speed_Y, x
        sec
        sbc #(1 << 1)
        sta a:EnemyBulletStruct::Speed_Y, x
        and #$7E
        bne @ClampBalloonY

        lda a:EnemyBulletStruct::Speed_Y, x
        ora #$80
        sta a:EnemyBulletStruct::Speed_Y, x
        bra @ClampBalloonY

@WaveGoingDown:
        inc a:EnemyBulletStruct::Y_Pos, x
        lda a:EnemyBulletStruct::Speed_Y, x
        clc
        adc #(1 << 1)
        sta a:EnemyBulletStruct::Speed_Y, x
        and #$7E
        cmp #(20 << 1)
        bcc @ClampBalloonY

        lda a:EnemyBulletStruct::Speed_Y, x
        and #$7F
        sta a:EnemyBulletStruct::Speed_Y, x

@ClampBalloonY:
        lda a:EnemyBulletStruct::Y_Pos, x
        cmp #16
        bcc @ForceMinY
        cmp #216
        bcc @DoneVertical
        lda #215
        sta a:EnemyBulletStruct::Y_Pos, x
        bra @DoneVertical
@ForceMinY:
        lda #16
        sta a:EnemyBulletStruct::Y_Pos, x

@DoneVertical:
        jsr UpdateBalloonHitbox
        rts

@Deactivate:
        lda #ENEMY_BULLET_INACTIVE
        sta a:EnemyBulletStruct::Active, x
        rts
.endproc

; =============================================================================
;   UpdateBalloonHitbox - Encolhe a hitbox conforme o balão murcha
;   Entrada: X = Ponteiro 16-bit para EnemyBulletStruct
; =============================================================================
.proc UpdateBalloonHitbox
        ; Define margem interna (inset) baseada no Life_Timer:
        ; 64..49 -> inset 0 (32x32)
        ; 48..33 -> inset 3 (26x26)
        ; 32..17 -> inset 6 (20x20)
        ; 16..1  -> inset 8 (16x16)
        lda a:EnemyBulletStruct::Life_Timer, x
        cmp #49
        bcs @Stage0
        cmp #33
        bcs @Stage1
        cmp #17
        bcs @Stage2

@Stage3:
        lda #8
        bra @CalcBox
@Stage2:
        lda #6
        bra @CalcBox
@Stage1:
        lda #3
        bra @CalcBox
@Stage0:
        lda #0

@CalcBox:
        sta z:DP_TEMP_00                ; DP_TEMP_00 = inset

        ; Hitbox_Y1 = Y_Pos + inset | Hitbox_Y2 = Y_Pos + 32 - inset
        lda a:EnemyBulletStruct::Y_Pos, x
        clc
        adc z:DP_TEMP_00
        sta a:EnemyBulletStruct::Hitbox_Y1, x

        lda a:EnemyBulletStruct::Y_Pos, x
        clc
        adc #32
        sec
        sbc z:DP_TEMP_00
        sta a:EnemyBulletStruct::Hitbox_Y2, x

        ; Hitbox_X1 = X_Pos + inset | Hitbox_X2 = X_Pos + 32 - inset
        rep #$20
        .a16
        lda z:DP_TEMP_00
        and #$00FF
        sta z:DP_TEMP_01

        lda a:EnemyBulletStruct::X_Pos, x
        clc
        adc z:DP_TEMP_01
        sta a:EnemyBulletStruct::Hitbox_X1, x

        lda a:EnemyBulletStruct::X_Pos, x
        clc
        adc #32
        sec
        sbc z:DP_TEMP_01
        sta a:EnemyBulletStruct::Hitbox_X2, x
        sep #$20
        .a8
        rts
.endproc

; =============================================================================
;   DrawAllEnemyBullets - Desenha os 4 quadrantes do balão murchando na OAM
;   Entrada/Saída: X = cursor atual na OAMMIRROR (preservado e avançado)
; =============================================================================
.proc DrawAllEnemyBullets
        ldy #0
@Loop:
        cpy #(ENEMY_BULLET_POOL_COUNT * 2)
        bcs @Done
        phy
        rep #$20
        .a16
        lda a:EnemyBullet_Pool, y
        tay
        sep #$20
        .a8
        jsr DrawSingleBalloon
        ply
        iny
        iny
        bra @Loop
@Done:
        rts
.endproc


.proc DrawSingleBalloon
        lda a:EnemyBulletStruct::Active, y
        bne @CheckOAMSpace
        rts

@CheckOAMSpace:
        cpx #(512 - 16)                 ; Garante espaço para 4 sprites (16 bytes)
        bcc @CalcScreenCoords
        rts

@CalcScreenCoords:
        rep #$20
        .a16
        lda a:EnemyBulletStruct::X_Pos, y
        sec
        sbc Camera_X
        sta z:DP_TEMP_00                ; Screen_X base (assinado)

        clc
        adc #32
        cmp #(256 + 32)
        sep #$20
        .a8
        bcc @ContinueDraw
        rts

@ContinueDraw:
        ; Se for MÍSSIL do DengueFlying (Active == 2), desenha os tiles $EA e $EC!
        lda a:EnemyBulletStruct::Active, y
        cmp #ENEMY_BULLET_MISSILE
        beq @DrawDengueObject

        ; Nos últimos 10 frames do balão, pisca antes de sumir
        lda a:EnemyBulletStruct::Life_Timer, y
        cmp #11
        bcs @CalcShrink
        and #$01
        bne @CalcShrink
        rts

@DrawDengueObject:
        lda a:EnemyBulletStruct::Speed_X, y
        bmi @DrawDengueObjLeft

@DrawDengueObjRight:
        ; Tile esquerdo = $EA (sem flip, attr $31)
        lda #0
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda a:EnemyBulletStruct::Y_Pos, y
        sta OAMMIRROR, x
        inx
        lda #$EA
        sta OAMMIRROR, x
        inx
        lda #$31
        sta OAMMIRROR, x
        inx

        ; Tile direito = $EC (sem flip, attr $31)
        lda #16
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda a:EnemyBulletStruct::Y_Pos, y
        sta OAMMIRROR, x
        inx
        lda #$EC
        sta OAMMIRROR, x
        inx
        lda #$31
        sta OAMMIRROR, x
        inx
        rts

@DrawDengueObjLeft:
        ; Tile esquerdo = $EC + H-Flip (attr $71)
        lda #0
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda a:EnemyBulletStruct::Y_Pos, y
        sta OAMMIRROR, x
        inx
        lda #$EC
        sta OAMMIRROR, x
        inx
        lda #$71
        sta OAMMIRROR, x
        inx

        ; Tile direito = $EA + H-Flip (attr $71)
        lda #16
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda a:EnemyBulletStruct::Y_Pos, y
        sta OAMMIRROR, x
        inx
        lda #$EA
        sta OAMMIRROR, x
        inx
        lda #$71
        sta OAMMIRROR, x
        inx
        rts

@CalcShrink:
        ; Calcula o fator de aproximação dos quadrantes (0, 3, 6 ou 8 px)
        lda a:EnemyBulletStruct::Life_Timer, y
        cmp #49
        bcs @Shrink0
        cmp #33
        bcs @Shrink1
        cmp #17
        bcs @Shrink2

@Shrink3:
        lda #3
        bra @StoreShrink
@Shrink2:
        lda #2
        bra @StoreShrink
@Shrink1:
        lda #1
        bra @StoreShrink
@Shrink0:
        lda #0

@StoreShrink:
        sta z:DP_TEMP_02                ; DP_TEMP_02 = shrink (0, 3, 6 ou 8)

        ; Top_Y = Y_Pos + shrink | Bot_Y = Y_Pos + 16 - shrink
        lda a:EnemyBulletStruct::Y_Pos, y
        clc
        adc z:DP_TEMP_02
        sta z:DP_TEMP_03                ; Top_Y

        lda a:EnemyBulletStruct::Y_Pos, y
        clc
        adc #16
        sec
        sbc z:DP_TEMP_02
        sta z:DP_TEMP_04                ; Bot_Y

        ; Verifica direção do voo (Speed_X >= 0: voa p/ direita; Speed_X < 0: voa p/ esquerda)
        lda a:EnemyBulletStruct::Speed_X, y
        bmi @DrawFlyingLeft

; -----------------------------------------------------------------------------
; VOANDO PARA A DIREITA (Speed_X > 0):
; Esquerda = Parte Maior ($E0, sem H-Flip) | Direita = Parte Menor ($2E, sem H-Flip)
; -----------------------------------------------------------------------------
@DrawFlyingRight:
        ; --- SPRITE 1: Topo-Esquerda ($2E normal) ---
        lda z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_03
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_SMALL
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_TOP_HVFLIP
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 2: Topo-Direita ($E0 normal) ---
        lda #16
        sec
        sbc z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_03
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_BIG
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_TOP_HVFLIP
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 3: Baixo-Esquerda ($2E + V-Flip) ---
        lda z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_04
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_SMALL
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_BOT_HFLIP
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 4: Baixo-Direita ($E0 + V-Flip) ---
        lda #16
        sec
        sbc z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_04
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_BIG
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_BOT_HFLIP
        sta OAMMIRROR, x
        inx
        rts

@DrawFlyingLeft:
        ; --- SPRITE 1: Topo-Esquerda ($E0 + H-Flip) ---
        lda z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_03
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_BIG
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_TOP_VFLIP
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 2: Topo-Direita ($2E + H-Flip) ---
        lda #16
        sec
        sbc z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_03
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_SMALL
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_TOP_VFLIP
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 3: Baixo-Esquerda ($E0 + H-Flip + V-Flip) ---
        lda z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_04
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_BIG
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_BOT_NORMAL
        sta OAMMIRROR, x
        inx

        ; --- SPRITE 4: Baixo-Direita ($2E + H-Flip + V-Flip) ---
        lda #16
        sec
        sbc z:DP_TEMP_02
        jsr @CalcQuadX
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_04
        sta OAMMIRROR, x
        inx
        lda #BALLOON_TILE_SMALL
        sta OAMMIRROR, x
        inx
        lda #BALLOON_ATTR_BOT_NORMAL
        sta OAMMIRROR, x
        inx
        rts


; Sub-rotina auxiliar: soma offset A (8-bit) a DP_TEMP_00 (Screen_X 16-bit)
@CalcQuadX:
        rep #$20
        .a16
        and #$00FF
        clc
        adc z:DP_TEMP_00
        sep #$20
        .a8
        rts
.endproc
