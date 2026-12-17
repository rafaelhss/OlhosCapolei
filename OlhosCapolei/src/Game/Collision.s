; -----------------------------------------------------------------------------
;   File: Collision.s
;   Description: Centralized AABB Collision Detection & Damage Pipeline
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     UpdateAllCollisions
.export     ApplyEdgeCollisions
.export     ExecuteSuperScreenDamage
.export IsHeroVulnerable
.export StartHeroDeath


;----- Imports -----------------------------------------------------------------
.import     BigHero
.import     VaderCrab, DengueCrab, RapaNuiCrab, PennyCrab
.import     Bullet_Pool
.import     Weapon_Pool
.import     Camera_X
.import     HUD_Last_Enemy_Ptr
.import     HUD_Dirty_Flag
.import     Mosaic_Level
.import     Enemy_AI_Pool
.import EnemyBullet_Pool
.import Collectibles_Mask, Collectibles_Count

.import Swarm_Prep_Timer, Swarm_Base_X
.import MiniCrab_Active, MiniCrab_X_Off, MiniCrab_Y

.import Super_Flash_Timer 
.import Screen_Shake_Timer




;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"
.INCLUDE "Audio.inc"
.INCLUDE "SpecialItems.inc"
.include "MediumCrab.inc"
;----- Constants ---------------------------------------------------------------
VADER_KNOCKBACK = 12

.segment "RODATA"
; Tabelas de ponteiros 16-bit para iteração limpa
ENEMY_POOL_COUNT = 4


Collectible_Bit_Table:
    .word $0001, $0002, $0004, $0008, $0010, $0020, $0040, $0080, $0100


.segment "CODE"

; =============================================================================
;   UpdateAllCollisions
;   Orquestrador único chamado pelo GameLoop do Main.s
; =============================================================================
.proc UpdateAllCollisions
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; 1. Limites da rua para o Herói
        jsr ApplyEdgeCollisions

        JSR CheckEnemyBulletsVsHero
        
        JSR CheckSpecialItemsVsHero
        
        JSR CheckMiniCrabSwarmVsHero
        
        jsr CheckMediumCrabsCollisions

        ; 2. Loop sobre todos os inimigos ativos
        ldx #0
@EnemyLoop:
        cpx #(ENEMY_POOL_COUNT * 2)
        bcs @DoneAllCollisions

        phx                             ; Preserva índice do loop de inimigos

        rep #$20
        .a16
        lda f:Enemy_AI_Pool, x
        sta z:DP_ENEMY_STRUCT_PTR       ; Define inimigo atual na Direct Page
        sep #$20
        .a8

        ; --- A. Dano do Inimigo contra o Herói ---
        ldy z:DP_ENEMY_STRUCT_PTR
        jsr ApplyDamageToHero

        ; --- B. Armas Arremessadas e Corpo-a-Corpo contra o Inimigo Atual ---
        ldx #0
@WeaponLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @CheckBulletsForEnemy

        phx                             ; Preserva índice do loop de armas
        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay                             ; Y = WeaponStruct atual
        sep #$20
        .a8

        jsr ApplyWeaponCollisions       ; Checa arremesso (THROWN)
        jsr ApplyMeleeWeaponCollisions  ; Checa porretada (Hitbox_Active)

        plx
        inx
        inx
        bra @WeaponLoop

        ; --- C. Projéteis (Bullet / Bullet2) contra o Inimigo Atual ---
@CheckBulletsForEnemy:
        ldx #0
@BulletLoop:
        cpx #(BULLET_POOL_COUNT * 2)
        bcs @NextEnemy

        phx                             ; Preserva índice do loop de balas
        rep #$20
        .a16
        lda a:Bullet_Pool, x
        tax                             ; X = BulletStruct atual
        sep #$20
        .a8

        jsr ApplyBulletCollisions

        plx
        inx
        inx
        bra @BulletLoop

@NextEnemy:
        plx                             ; Restaura índice do loop de inimigos
        inx
        inx
        bra @EnemyLoop

@DoneAllCollisions:
        plp
        rts
.endproc



; =============================================================================
;   CheckSpecialItemsVsHero
;   Coleta automática 2.5D usando z:DP_HERO_CENTER_X e z:DP_HERO_CENTER_Y
; =============================================================================
; =============================================================================
;   CheckSpecialItemsVsHero
;   Coleta automática 2.5D usando z:DP_HERO_CENTER_X e z:DP_HERO_CENTER_Y
; =============================================================================
.proc CheckSpecialItemsVsHero
        ; Não coleta se o herói estiver morrendo ou morto
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DYING
        beq @DoneAll
        cmp #STATE_DEAD
        beq @DoneAll

        ldx #0
@ItemLoop:
        cpx #(SPECIAL_ITEM_POOL_COUNT * 2)
        bcs @DoneAll

        phx
        rep #$20
        .a16
        lda f:SpecialItem_Pool, x
        tay                             ; Y = SpecialItemStruct atual
        sep #$20
        .a8
        jsr @CheckSingleItem
        plx

        inx
        inx
        bra @ItemLoop

@DoneAll:
        rts

@CheckSingleItem:
        lda a:SpecialItemStruct::Active, y
        cmp #SPECIAL_ITEM_ACTIVE
        beq @Continue
        jmp @NoPickup

@Continue:
        ; Configura raio horizontal e referência Y equivalente ao centro do herói
        LDA a:SpecialItemStruct::Type, y
        cmp #1
        beq @SetupCollectibleBounds


@SetupPowerUpBounds:
        lda #20                         ; Tolerância X (16 + 4)
        sta z:DP_TEMP_02
        lda a:SpecialItemStruct::Base_Ground_Y, y
        sec
        sbc #16                         ; (Base_Ground_Y + 16) - 32 = alinhado exato com DP_HERO_CENTER_Y!
        sta z:DP_TEMP_03
        lda #8                          ; Offset até o centro X do sprite 16x16
        bra @TestAxisX

@SetupCollectibleBounds:
        lda #24                         ; Tolerância X: 16 (meio herói) + 8 (raio do item 32x32)
        sta z:DP_TEMP_02
        lda a:SpecialItemStruct::Base_Ground_Y, y
        sta z:DP_TEMP_03                ; (Base_Ground_Y + 32) - 32 = alinhado exato com DP_HERO_CENTER_Y!
        lda #16                         ; Offset até o centro X do sprite 32x32


@TestAxisX:
        ; Centro X do Item = Item.X_Pos + offset_centro
        rep #$20
        .a16
        and #$00FF
        clc
        adc a:SpecialItemStruct::X_Pos, y
        sta z:DP_TEMP_00                ; Centro X do item

        ; Distância horizontal |DP_HERO_CENTER_X - Item_Center_X|
        lda z:DP_HERO_CENTER_X
        sec
        sbc z:DP_TEMP_00
        bcs @AbsXDone
        eor #$FFFF
        inc a
@AbsXDone:
        sta z:DP_TEMP_00
        lda z:DP_TEMP_02
        and #$00FF
        cmp z:DP_TEMP_00
        sep #$20
        .a8
        bcc @NoPickup                   ; Fora do alcance horizontal

@TestAxisY:
        ; Distância vertical 2.5D usando z:DP_HERO_CENTER_Y (byte baixo)
        lda z:DP_HERO_CENTER_Y
        sec
        sbc z:DP_TEMP_03
        bpl @AbsYDone
        eor #$FF
        inc a
@AbsYDone:
        cmp #14                         ; Tolerância de profundidade vertical (14px)
        bcs @NoPickup

        ; =====================================================================
        ; ITEM COLETADO!
        ; =====================================================================
        lda #SPECIAL_ITEM_INACTIVE
        sta a:SpecialItemStruct::Active, y

        LDA a:SpecialItemStruct::Type, y
        cmp #1
        beq @CollectCollectible
        cmp #2
        beq @CollectSuperItem


@CollectPowerUp:
        lda BigHero + BigHeroStruct::HP
        cmp BigHero + BigHeroStruct::Max_HP
        bcs @PowerUpDone                ; Já está com HP cheio (8), não ultrapassa
        inc a
        sta BigHero + BigHeroStruct::HP
        lda #1
        sta HUD_Dirty_Flag              ; Atualiza barra de vida no BG3
@PowerUpDone:
        rts

@CollectSuperItem:
        lda BigHero + BigHeroStruct::Super_Meter
        cmp #HERO_SUPER_MAX
        bcs @SuperItemDone              ; Já está em 8/8
        inc a
        sta BigHero + BigHeroStruct::Super_Meter
        lda #1
        sta HUD_Dirty_Flag              ; Acende mais 1 bloco da barra de Super no HUD
        lda #SFX_STONE_HIT              ; Ou som de coleta de sua preferência
        jsr PlaySFX
@SuperItemDone:
        rts

@CollectCollectible:
        lda a:SpecialItemStruct::Collectible_ID, y
        cmp #COLLECTIBLE_MAX_COUNT
        bcs @CollectibleDone            ; Proteção contra ID >= 9

        asl a                           ; Índice * 2
        tax

        rep #$20
        .a16
        lda a:Collectible_Bit_Table, x
        sta z:DP_TEMP_00                ; Máscara do item coletado

        and Collectibles_Mask           ; Já foi coletado antes?
        bne @AlreadyCollected16

        lda Collectibles_Mask
        ora z:DP_TEMP_00
        sta Collectibles_Mask
        sep #$20
        .a8
        inc Collectibles_Count          ; Soma +1 no total da campanha (0..9)
        rts

@AlreadyCollected16:
        sep #$20
        .a8
@CollectibleDone:
        rts

@NoPickup:
        rts
.endproc


; =============================================================================
;   ApplyBulletCollisions (Unificada: funciona para Bullet, Bullet2, etc.)
;   Entrada: X = Ponteiro 16-bit para BulletStruct
;            z:DP_ENEMY_STRUCT_PTR = Ponteiro 16-bit para MeleeCrabStruct
; =============================================================================
.proc ApplyBulletCollisions
        lda a:BulletStruct::Active, x
        cmp #BULLET_STATE_ACTIVE
        beq @CheckEnemyVulnerable
        rts

@CheckEnemyVulnerable:
        jsr IsEnemyVulnerable
        bcs @NoCollision                ; Carry Set = invulnerável (Y já sai = DP_ENEMY_STRUCT_PTR)

@StartAABB:
        ; --- EIXO X EM 16-BIT COMPLETO ---
        rep #$20
        .a16
        lda a:BulletStruct::X_Pos, x
        clc
        adc #16
        cmp a:MeleeCrabStruct::Hurtbox_X1, y
        bcc @NoCollision16
        beq @NoCollision16

        lda a:BulletStruct::X_Pos, x
        cmp a:MeleeCrabStruct::Hurtbox_X2, y
        bcs @NoCollision16

        ; --- VOLTA PARA 8-BIT PARA O EIXO Y ---
        sep #$20
        .a8
        lda a:BulletStruct::Y_Pos, x
        clc
        adc #16
        cmp a:MeleeCrabStruct::Hurtbox_Y1, y
        bcc @NoCollision
        beq @NoCollision

        lda a:BulletStruct::Y_Pos, x
        cmp a:MeleeCrabStruct::Hurtbox_Y2, y
        bcs @NoCollision

        ; =====================================================================
        ; IMPACTO CONFIRMADO
        ; =====================================================================
        lda #BULLET_STATE_INACTIVE
        sta a:BulletStruct::Active, x
        
        ; Toca som de impacto do projétil
        lda #SFX_WOOD_HIT
        jsr PlaySFX


        lda #30
        sta z:DP_TEMP_00                ; HurtTimer = 30
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #VADER_KNOCKBACK
        sta z:DP_TEMP_02                ; Knockback = 12

        lda a:BulletStruct::Speed_X, x
        sta z:DP_TEMP_03                ; Direção pelo sinal de Speed_X

        jsr ApplyEnemyHit
        rts

@NoCollision16:
        sep #$20
        .a8
@NoCollision:
        rts
.endproc


; =============================================================================
;   ApplyWeaponCollisions (Armas Arremessadas - WEAPON_STATE_THROWN)
;   Entrada: Y = Ponteiro 16-bit para WeaponStruct
;            z:DP_ENEMY_STRUCT_PTR = Ponteiro 16-bit para MeleeCrabStruct
; =============================================================================
.proc ApplyWeaponCollisions
        LDA a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_THROWN
        beq @CheckEnemyVulnerable
        cmp #WEAPON_STATE_TO_CONTAINER
        beq @CheckEnemyVulnerable
        rts

@CheckEnemyVulnerable:
        sty z:DP_WEAPON_POOL_PTR        ; Preserva Y da arma
        jsr IsEnemyVulnerable
        bcc @StartAABB                  ; Carry Clear = vulnerável
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma e sai
        rts

@StartAABB:
        ldy z:DP_WEAPON_POOL_PTR        ; Y = Arma ativa
        ldx z:DP_ENEMY_STRUCT_PTR       ; X = Inimigo ativo

        ; --- EIXO X EM 16-BIT COMPLETO ---
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        clc
        adc #16
        cmp a:MeleeCrabStruct::Hurtbox_X1, x
        bcc @NoCollision16
        beq @NoCollision16

        lda a:WeaponStruct::X_Pos, y
        cmp a:MeleeCrabStruct::Hurtbox_X2, x
        bcs @NoCollision16

        ; --- VOLTA PARA 8-BIT PARA O EIXO Y ---
        sep #$20
        .a8
        lda a:WeaponStruct::Y_Pos, y
        clc
        adc #16
        cmp a:MeleeCrabStruct::Hurtbox_Y1, x
        bcc @NoCollision
        beq @NoCollision

        lda a:WeaponStruct::Y_Pos, y
        cmp a:MeleeCrabStruct::Hurtbox_Y2, x
        bcs @NoCollision

        ; =====================================================================
        ; IMPACTO CONFIRMADO (Arma Arremessada)
        ; =====================================================================
        ; Toca som de impacto de arma arremessada
        lda #SFX_STONE_HIT
        jsr PlaySFX


        lda #30
        sta z:DP_TEMP_00                ; HurtTimer = 30
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #VADER_KNOCKBACK
        sta z:DP_TEMP_02                ; Knockback = 12

        lda a:WeaponStruct::Speed_X, y
        sta z:DP_TEMP_03                ; Salva direção antes do ricochete

        jsr ApplyEnemyHit

        ; Restaura Y da arma e aplica o ricochete
        ldy z:DP_WEAPON_POOL_PTR
        lda z:DP_TEMP_03
        eor #$FF
        clc
        adc #1
        sta a:WeaponStruct::Speed_X, y  ; Inverte o vetor horizontal

        lda #$FC                        ; Quique para cima (-4)
        sta a:WeaponStruct::Speed_Y, y
        rts

@NoCollision16:
        sep #$20
        .a8
@NoCollision:
        ldy z:DP_WEAPON_POOL_PTR
        rts
.endproc


; =============================================================================
;   ApplyMeleeWeaponCollisions (Armas Brancas / Porretada)
;   Entrada: Y = Ponteiro 16-bit para WeaponStruct
;            z:DP_ENEMY_STRUCT_PTR = Ponteiro 16-bit para MeleeCrabStruct
; =============================================================================
.proc ApplyMeleeWeaponCollisions
        lda a:WeaponStruct::Hitbox_Active, y
        bne @CheckEnemyVulnerable
        rts

@CheckEnemyVulnerable:
        sty z:DP_WEAPON_POOL_PTR        ; Preserva Y da arma
        jsr IsEnemyVulnerable
        bcc @StartAABB                  ; Carry Clear = vulnerável
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma e sai
        rts


@StartAABB:
        ldy z:DP_WEAPON_POOL_PTR        ; Y = Arma ativa
        ldx z:DP_ENEMY_STRUCT_PTR       ; X = Inimigo ativo

        rep #$20
        .a16

        lda a:WeaponStruct::Hitbox_X2, y
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_X1, x
        cmp $00
        bcc :+
        jmp @MeleeNoCollision

:       lda a:WeaponStruct::Hitbox_X1, y
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_X2, x
        cmp $00
        bcs :+
        jmp @MeleeNoCollision

:       lda a:WeaponStruct::Hitbox_Y2, y
        and #$00FF
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_Y1, x
        and #$00FF
        cmp $00
        bcc :+
        jmp @MeleeNoCollision

:       lda a:WeaponStruct::Hitbox_Y1, y
        and #$00FF
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_Y2, x
        and #$00FF
        cmp $00
        bcs @MeleeConfirmouImpacto
        jmp @MeleeNoCollision

@MeleeConfirmouImpacto:
        ; Toca som de impacto da porretada
        lda #SFX_IRON_HIT
        jsr PlaySFX

        sep #$20
        .a8


        ; Desativa hitbox da arma imediatamente
        ldy z:DP_WEAPON_POOL_PTR
        lda #$00
        sta a:WeaponStruct::Hitbox_Active, y

        lda #10
        sta z:DP_TEMP_00                ; HurtTimer = 10
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #16
        sta z:DP_TEMP_02                ; Knockback Melee = 16

        ; Converte Facing (0 = Direita, 1 = Esquerda) para sinal (0 ou $80)
        stz z:DP_TEMP_03
        lda BigHero + BigHeroStruct::Facing
        beq @DisparaHit
        lda #$80
        sta z:DP_TEMP_03

@DisparaHit:
        jsr ApplyEnemyHit

        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma
        rts

@MeleeNoCollision:
        sep #$20
        .a8
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma
        rts
.endproc


; =============================================================================
;   ApplyDamageToHero
;   Entrada: Y = Ponteiro 16-bit para MeleeCrabStruct
; =============================================================================
.proc ApplyDamageToHero
        jsr CanHeroTakeDamage
        bcs @Abort

        jsr CheckCrabHeroAABB
        bcs @Abort

        jsr ExecuteHeroHit

@Abort:
        rts
.endproc

; Entrada: Y = ponteiro para MeleeCrabStruct
.proc CanHeroTakeDamage
        jsr IsHeroVulnerable
        bcs @Invalid

        lda a:MeleeCrabStruct::Hitbox_Active, y
        beq @Invalid

        clc
        rts

@Invalid:
        sec
        rts
.endproc


; Entrada: Y = ponteiro para MeleeCrabStruct
; Saída:   Carry Clear = colidiu | Carry Set = não colidiu (.a8 garantido)
.proc CheckCrabHeroAABB
        rep #$20
        .a16

        ; --- EIXO X (16-bit completo) ---
        lda a:MeleeCrabStruct::Hitbox_X2, y
        sta $00
        lda BigHero + BigHeroStruct::Hurtbox_X1
        cmp $00
        bcs @Miss

        lda a:MeleeCrabStruct::Hitbox_X1, y
        sta $00
        lda BigHero + BigHeroStruct::Hurtbox_X2
        cmp $00
        bcc @Miss
        beq @Miss

        ; --- EIXO Y (8-bit com máscara) ---
        lda a:MeleeCrabStruct::Hitbox_Y2, y
        and #$00FF
        sta $00
        lda BigHero + BigHeroStruct::Hurtbox_Y1
        and #$00FF
        cmp $00
        bcs @Miss

        lda a:MeleeCrabStruct::Hitbox_Y1, y
        and #$00FF
        sta $00
        lda BigHero + BigHeroStruct::Hurtbox_Y2
        and #$00FF
        cmp $00
        bcc @Miss
        beq @Miss

@Hit:
        sep #$20
        .a8
        clc
        rts

@Miss:
        sep #$20
        .a8
        sec
        rts
.endproc

; Entrada: Y = ponteiro para MeleeCrabStruct | .a8
.proc ExecuteHeroHit
        ; Toca som quando o BigHero leva dano
        lda #SFX_TOING
        jsr PlaySFX

        stz BigHero + BigHeroStruct::Hurtbox_Active
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y

        ; Subtração saturada de HP
        lda BigHero + BigHeroStruct::HP
        sec
        sbc #1
        bcs @SaveHP
        lda #0

@SaveHP:
        sta BigHero + BigHeroStruct::HP

        lda #1
        sta HUD_Dirty_Flag

        lda BigHero + BigHeroStruct::HP
        beq @StartHeroDeath

        ; Sobreviveu: hitstun + tremida + knockback
        lda #30
        sta BigHero + BigHeroStruct::HurtTimer

        lda #3
        sta Mosaic_Level

        phy
        jsr TriggerHeroDamageEffect
        ply
        rts

@StartHeroDeath:
        jmp StartHeroDeath

.endproc


; =============================================================================
;   TriggerHeroDamageEffect
;   Entrada: Y = ponteiro para MeleeCrabStruct
; =============================================================================
.proc TriggerHeroDamageEffect
        ;HURT_TIME       = 30
        HURT_TIME = 40                  ; Cobre os 32 frames no ar + 8 frames levantando no caso de super knockback

        KNOCKBACK_FORCE = 8

        lda #HURT_TIME
        sta BigHero + BigHeroStruct::HurtTimer

        ; --- CONTROLE DE 3 HITS SEGUIDOS ---
        inc BigHero + BigHeroStruct::Consecutive_Hits
        lda BigHero + BigHeroStruct::Consecutive_Hits
        cmp #3
        bcc @NormalKnockback

        ; --- ATIVA SUPER KNOCKBACK (80px = 16 frames * 5px) ---
        stz BigHero + BigHeroStruct::Consecutive_Hits
        lda #32
        STA BigHero + BigHeroStruct::SuperKnock_Timer
        
        LDA a:MeleeCrabStruct::Facing, y
        bne @SuperPushRight
        lda #1
        sta BigHero + BigHeroStruct::SuperKnock_Dir     ; 1 = Esquerda
        rts

@SuperPushRight:
        stz BigHero + BigHeroStruct::SuperKnock_Dir     ; 0 = Direita
        rts

@NormalKnockback:
        lda a:MeleeCrabStruct::Facing, y
        bne @PushToRight

@PushToLeft:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #SCREEN_LEFT
        sta z:DP_TEMP_00

        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #KNOCKBACK_FORCE
        bcc @ClampLeft

        cmp z:DP_TEMP_00
        bcs @SaveAndFinish

@ClampLeft:
        lda z:DP_TEMP_00

@SaveAndFinish:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts

@PushToRight:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 32)
        sta z:DP_TEMP_00

        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #KNOCKBACK_FORCE

        cmp z:DP_TEMP_00
        bcc @SaveRight

        lda z:DP_TEMP_00

@SaveRight:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts
.endproc


; =============================================================================
;   ApplyEdgeCollisions
;   Mantém o BigHero dentro dos limites horizontais do mundo e verticais da rua
; =============================================================================
.proc ApplyEdgeCollisions
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        cmp #$F000
        bcc @CheckHeroRight
        lda #0
        sta BigHero + BigHeroStruct::X_Pos
        bra @CheckHeroRightDone

@CheckHeroRight:
        lda BigHero + BigHeroStruct::X_Pos
        cmp #(WORLD_RIGHT - 32)
        bcc @CheckHeroRightDone
        lda #(WORLD_RIGHT - 32)
        sta BigHero + BigHeroStruct::X_Pos

@CheckHeroRightDone:
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::Y_Pos
        cmp #STREET_TOP_Y
        bcs @CheckHeroBottom
        lda #STREET_TOP_Y
        sta BigHero + BigHeroStruct::Y_Pos
        rts

@CheckHeroBottom:
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #STREET_BOTTOM_Y
        bcc @Done
        lda #STREET_BOTTOM_Y
        sta BigHero + BigHeroStruct::Y_Pos

@Done:
        rts
.endproc


; =============================================================================
;   ApplyEnemyHit
;   Entrada: z:DP_ENEMY_STRUCT_PTR = Inimigo atingido
;            z:DP_TEMP_00 = HurtTimer
;            z:DP_TEMP_01 = Dano
;            z:DP_TEMP_02 = Força do Knockback
;            z:DP_TEMP_03 = Direção (0 = Direita, $80 = Esquerda)
; =============================================================================
.proc ApplyEnemyHit

        stz BigHero + BigHeroStruct::Consecutive_Hits   ; Acertou o inimigo: reseta sequência!

        ldy z:DP_ENEMY_STRUCT_PTR       ; Y = Inimigo atingido
        sty HUD_Last_Enemy_Ptr          ; Atualiza alvo no HUD
        lda #1
        sta HUD_Dirty_Flag

        ; --- INTERRUPÇÃO DE ATAQUE (HITSTUN CANCELA PREPARO/GOLPE) ---
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, y

        ; --- CONVERSÃO DO DENGUE VOADOR PARA TERRESTRE NO 1º HIT ---
        ; --- CONVERSÃO DO DENGUE VOADOR PARA TERRESTRE NO 1º HIT ---
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_DENGUE_FLYING
        bne @NormalStateReset

        lda #ENEMY_TYPE_DENGUE
        sta a:MeleeCrabStruct::Enemy_Type, y

        ; Mantém Y_Pos no céu (onde levou a pedrada) e define o alvo no chão (Base_Ground_Y)
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #STREET_TOP_Y
        bcs @CheckGroundBottom
        lda #STREET_TOP_Y
@CheckGroundBottom:
        cmp #STREET_BOTTOM_Y
        bcc @SaveGroundY
        lda #STREET_BOTTOM_Y
@SaveGroundY:
        sta a:MeleeCrabStruct::Base_Ground_Y, y

        lda #<(-2)                      ; Pequeno impulso para cima antes de cair em arco!
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        lda #STATE_SPAWNING             ; UpdateSpawningState faz ele cair por gravidade até Base_Ground_Y!
        sta a:MeleeCrabStruct::State, y
        bra @SkipWalkStateReset         ; <-- IMPORTANTE: impede que o código abaixo mude State para WALKING!

@NormalStateReset:
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y

@SkipWalkStateReset:


@ApplyDamageValue:

        ; 1. Aplica Dano com Subtração Saturada
        lda a:MeleeCrabStruct::HP, y
        sec
        sbc z:DP_TEMP_01
        bcs @SalvaHP
        lda #0
@SalvaHP:
        sta a:MeleeCrabStruct::HP, y
        beq @GolpeDerradeiro            ; Se HP zerou, arremesso de 120px + Morte

        ; 2. Inimigo sobreviveu: incrementa contador de combo
        lda a:MeleeCrabStruct::Hit_Combo_Count, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Hit_Combo_Count, y
        cmp #4
        bcs @AtivaMegaKnockback         ; 4ª pancada: arremesso de 120px

        ; --- PANCADA NORMAL (1ª, 2ª ou 3ª) ---
        lda #0
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        lda z:DP_TEMP_00
        sta a:MeleeCrabStruct::HurtTimer, y

        lda z:DP_TEMP_03                ; Direção (0 = Direita, $80 = Esquerda)
        bmi @EmpurraParaEsquerda

@EmpurraParaDireita:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 48)
        sta z:DP_TEMP_00

        lda z:DP_TEMP_02
        and #$00FF
        clc
        adc a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_00
        bcc @SaveKnockRight
        lda z:DP_TEMP_00
@SaveKnockRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        rts

@EmpurraParaEsquerda:
        rep #$20
        .a16
        lda z:DP_TEMP_02
        and #$00FF
        sta z:DP_TEMP_00

        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcc @ClampKnockLeft
        cmp Camera_X
        bcs @SaveKnockLeft
@ClampKnockLeft:
        lda Camera_X
@SaveKnockLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        rts

        ; --- MEGA KNOCKBACK DE 120PX (4ª PANCADA OU GOLPE FATAL) ---
@GolpeDerradeiro:
        LDA a:MeleeCrabStruct::Drop_Type, y
        beq @SemDrop
        jsr SpawnSpecialItem            ; A = Drop_Type, Y = Inimigo
        lda #DROP_TYPE_NONE
        sta a:MeleeCrabStruct::Drop_Type, y ; Garante drop unico mesmo se reaproveitado
@SemDrop:
        lda #STATE_DYING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y
        sta a:MeleeCrabStruct::Dying_Timer, y
        sta a:MeleeCrabStruct::Dying_Anim_Frame, y
        lda #15
        sta a:MeleeCrabStruct::Dying_Anim_Timer, y

@AtivaMegaKnockback:
        lda #0
        sta a:MeleeCrabStruct::Hit_Combo_Count, y
        lda #20
        sta a:MeleeCrabStruct::HurtTimer, y

        lda z:DP_TEMP_03
        bmi @SetMegaKnockLeft
        lda #6
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        rts

@SetMegaKnockLeft:
        lda #<(-6)
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        rts
.endproc

; =============================================================================
;   CheckEnemyBulletsVsHero
;   Verifica colisão AABB dos balões inimigos contra BigHero e aplica knockback
; =============================================================================
.proc CheckEnemyBulletsVsHero
        jsr IsHeroVulnerable
        bcs @DoneAll

        ldx #0
@BalloonLoop:
        cpx #(ENEMY_BULLET_POOL_COUNT * 2)
        bcs @DoneAll

        phx
        rep #$20
        .a16
        lda a:EnemyBullet_Pool, x
        tax                             ; Y = Ponteiro para EnemyBulletStruct
        sep #$20
        .a8
        jsr @CheckSingleBalloon
        plx

        ; Se o herói entrou em HurtTimer ou morreu neste balão, interrompe
        lda BigHero + BigHeroStruct::HurtTimer
        bne @DoneAll
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DYING
        beq @DoneAll

        inx
        inx
        bra @BalloonLoop

@DoneAll:
        rts


@CheckSingleBalloon:
        lda a:EnemyBulletStruct::Active, x
        BNE @IsActive
        rts

@IsActive:
        ; Se for MÍSSIL (Active == 2), veio do ar em diagonal: vai direto para AABB!
        cmp #2
        beq @CheckAABB

        ; Checagem de profundidade 2.5D apenas para balão terrestre (Active == 1):
        sep #$20
        .a8
        lda a:EnemyBulletStruct::Y_Pos, x
        sec
        sbc #12                         ; Converte altura da mão para linha do chão
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        bpl @AbsDepthY
        eor #$FF
        inc a
@AbsDepthY:
        cmp #16                         ; Tolerância de profundidade: 16px para cima ou para baixo
        bcc @CheckAABB
        rts


@CheckAABB:
        rep #$20
        .a16


        ; Eixo X (16-bit)
        lda a:EnemyBulletStruct::Hitbox_X2, x
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::Hurtbox_X1
        cmp z:DP_TEMP_00
        BCC @CheckX2
        jmp @Miss16

@CheckX2:
        rep #$20
        .a16

        lda a:EnemyBulletStruct::Hitbox_X1, x
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::Hurtbox_X2
        cmp z:DP_TEMP_00
        BEQ @ForceMissX
        bcs @CheckY1
@ForceMissX:
        JMP @Miss16

@CheckY1:
        ; Eixo Y (8-bit com máscara)
        lda a:EnemyBulletStruct::Hitbox_Y2, x
        and #$00FF
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::Hurtbox_Y1
        and #$00FF
        cmp z:DP_TEMP_00
        bcc @CheckY2
        jmp @Miss16                     ; Hurtbox_Y1 >= Hitbox_Y2 -> balão acima da cabeça

@CheckY2:
        lda a:EnemyBulletStruct::Hitbox_Y1, x
        and #$00FF
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::Hurtbox_Y2
        and #$00FF
        cmp z:DP_TEMP_00
        beq @ForceMissY
        bcs @HitConfirmed               ; Hurtbox_Y2 > Hitbox_Y1 -> COLIDIU!
@ForceMissY:
        jmp @Miss16

@HitConfirmed:
        ; --- IMPACTO CONFIRMADO! ---
        sep #$20
        .a8
        lda #ENEMY_BULLET_INACTIVE
        sta a:EnemyBulletStruct::Active, x

        lda #SFX_TOING
        jsr PlaySFX

        stz BigHero + BigHeroStruct::Hurtbox_Active

        lda BigHero + BigHeroStruct::HP
        sec
        sbc #1
        bcs @SaveHP
        lda #0
@SaveHP:
        sta BigHero + BigHeroStruct::HP
        lda #1
        sta HUD_Dirty_Flag

        lda BigHero + BigHeroStruct::HP
        beq @HeroDied

        lda #30
        sta BigHero + BigHeroStruct::HurtTimer
        lda #3
        sta Mosaic_Level

        ; --- CONTROLE DE 3 HITS SEGUIDOS (BALÃO) ---
        inc BigHero + BigHeroStruct::Consecutive_Hits
        lda BigHero + BigHeroStruct::Consecutive_Hits
        cmp #3
        bcc @NormalBalloonKnockback

        stz BigHero + BigHeroStruct::Consecutive_Hits
        lda #32
        sta BigHero + BigHeroStruct::SuperKnock_Timer

        lda a:EnemyBulletStruct::Speed_X, x
        bmi @SuperBalloonLeft
        stz BigHero + BigHeroStruct::SuperKnock_Dir     ; 0 = Direita
        rts
@SuperBalloonLeft:
        lda #1
        sta BigHero + BigHeroStruct::SuperKnock_Dir     ; 1 = Esquerda
        rts

@NormalBalloonKnockback:
        ; Knockback direcional baseado no Speed_X do balão
        lda a:EnemyBulletStruct::Speed_X, x
        bmi @KnockHeroLeft

@KnockHeroRight:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 32)
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #10
        cmp z:DP_TEMP_00
        bcc @SaveHeroX
        lda z:DP_TEMP_00
        bra @SaveHeroX

@KnockHeroLeft:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #SCREEN_LEFT
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #10
        bcc @ClampHeroLeft
        cmp z:DP_TEMP_00
        bcs @SaveHeroX
@ClampHeroLeft:
        lda z:DP_TEMP_00

@SaveHeroX:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts

@HeroDied:
        jmp StartHeroDeath


@Miss16:
        sep #$20
        .a8
@Miss:
        rts
.endproc


; =============================================================================
;   IsEnemyVulnerable
;   Verifica se o inimigo atual pode receber dano (não está morrendo/morto,
;   não está em hitstun e não é Stomper no meio do salto).
;   Entrada: z:DP_ENEMY_STRUCT_PTR = Ponteiro 16-bit para MeleeCrabStruct
;   Saída:   Carry Clear = Vulnerável | Carry Set = Invulnerável (abortar)
;   Nota:    Altera Y para z:DP_ENEMY_STRUCT_PTR
; =============================================================================
.proc IsEnemyVulnerable
        ldy z:DP_ENEMY_STRUCT_PTR

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @Invulnerable               ; Ignora STATE_DYING, STATE_DEAD, PRE_SPAWN, SPAWNING

        lda a:MeleeCrabStruct::HurtTimer, y
        bne @Invulnerable

        ; Invencível enquanto estiver no ar durante o salto do Stomper
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_RAPA
        bne @Vulnerable
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @Vulnerable
        lda a:MeleeCrabStruct::Spawn_Vel_Y, y
        bne @Invulnerable

@Vulnerable:
        clc
        rts

@Invulnerable:
        sec
        rts
.endproc

; =============================================================================
;   IsHeroVulnerable
;   Verifica se BigHero pode receber dano (vivo, sem HurtTimer, Hurtbox ativa)
;   Saída: Carry Clear = Vulnerável | Carry Set = Invulnerável
; =============================================================================
.proc IsHeroVulnerable
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DYING
        beq @Invulnerable
        cmp #STATE_DEAD
        beq @Invulnerable

        lda BigHero + BigHeroStruct::HurtTimer
        bne @Invulnerable

        lda BigHero + BigHeroStruct::Hurtbox_Active
        beq @Invulnerable

        clc
        rts

@Invulnerable:
        sec
        rts
.endproc

; =============================================================================
;   StartHeroDeath
;   Transiciona BigHero para STATE_DYING e zera todos os timers de combate
; =============================================================================
.proc StartHeroDeath
        lda #STATE_DYING
        sta BigHero + BigHeroStruct::State
        stz BigHero + BigHeroStruct::HurtTimer
        stz BigHero + BigHeroStruct::Dying_Timer
        stz BigHero + BigHeroStruct::Dying_Anim_Frame
        lda #15
        sta BigHero + BigHeroStruct::Dying_Anim_Timer
        stz BigHero + BigHeroStruct::Consecutive_Hits
        stz BigHero + BigHeroStruct::SuperKnock_Timer
        rts
.endproc


; =============================================================================
;   CheckMiniCrabSwarmVsHero
;   Verifica colisão 2.5D do arrastão de Mini Crabs contra o BigHero
; =============================================================================
.proc CheckMiniCrabSwarmVsHero
        ; Não causa dano durante o aviso no topo
        lda Swarm_Prep_Timer
        beq @Continue
        RTS

@Continue:

        jsr IsHeroVulnerable
        bcs @Exit

        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        beq @Exit

        ldy #0
@Loop:
        cpy #16                         ; SWARM_COUNT = 16
        bcs @Exit

        lda MiniCrab_Active, y
        beq @Next

        lda MiniCrab_Y, y
        cmp #143                        ; SWARM_TOP_Y = 143
        bcc @Next

        ; 1. Profundidade 2.5D: |MiniCrab_Y - (BigHero.Y_Pos + 40)| < 12
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #40
        sec
        sbc MiniCrab_Y, y
        bpl @AbsY
        eor #$FF
        inc a
@AbsY:
        cmp #12
        bcs @Next

        ; 2. Eixo X (16-bit): |MiniCrab_World_X - (BigHero.X_Pos + 8)| < 16
        rep #$20
        .a16
        lda MiniCrab_X_Off, y
        and #$00FF
        clc
        adc Swarm_Base_X
        sec
        sbc BigHero + BigHeroStruct::X_Pos
        sec
        sbc #8
        bpl @AbsX
        eor #$FFFF
        inc a
@AbsX:
        cmp #16
        sep #$20
        .a8
        bcs @Next

        ; --- IMPACTO CONFIRMADO! ---
        lda #SFX_TOING
        jsr PlaySFX

        stz BigHero + BigHeroStruct::Hurtbox_Active

        lda BigHero + BigHeroStruct::HP
        sec
        sbc #2
        bcs @SaveHP
        lda #0
@SaveHP:
        sta BigHero + BigHeroStruct::HP

        lda #1
        sta HUD_Dirty_Flag              ; <-- Atualiza a barra de vida na tela!

        lda BigHero + BigHeroStruct::HP
        beq @HeroDied

        lda #25
        sta BigHero + BigHeroStruct::HurtTimer
        lda #3
        sta Mosaic_Level
        rts

@HeroDied:
        jmp StartHeroDeath

@Next:
        iny
        bra @Loop

@Exit:
        rts
.endproc


.proc ExecuteSuperScreenDamage
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz BigHero + BigHeroStruct::Super_Meter
        lda #1
        sta HUD_Dirty_Flag
        lda #25
        sta Screen_Shake_Timer

        lda #SFX_IRON_HIT
        jsr PlaySFX

        ; Limpa eventuais Mini Crabs do arrastão
        ldy #0
@ClearSwarmLoop:
        cpy #SWARM_COUNT
        bcs @DamageMainEnemies
        lda #0
        sta MiniCrab_Active, y
        iny
        bra @ClearSwarmLoop

; Limpa eventuais MediumCrabs ativos na tela durante o Super
ldy #0
@ClearMediumCrabsLoop:
        cpy #(MEDIUM_CRAB_POOL_COUNT * 2)
        bcs @DamageMainEnemies
        rep #$20
        .a16
        lda a:MediumCrab_Pool, y
        tax
        sep #$20
        .a8
        lda a:MediumCrabStruct::State, x
        cmp #STATE_WALKING
        bne @NextClearMedium
        lda #STATE_DYING
        sta a:MediumCrabStruct::State, x
        lda #0
        sta a:MediumCrabStruct::Dying_Timer, x
@NextClearMedium:
        iny
        iny
        bra @ClearMediumCrabsLoop



        ; Percorre os 4 slots principais de inimigos e aplica 10 de dano em cada vivo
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
        bcs @NextSuperEnemy             ; Ignora mortos, morrendo ou ainda não spawnados

        ; Configura parâmetros para ApplyEnemyHit: 10 de dano + mega knockback!
        lda #20
        sta z:DP_TEMP_00                ; HurtTimer = 20
        lda #HERO_SUPER_DAMAGE          ; 10 pontos de HP!
        sta z:DP_TEMP_01
        lda #24
        sta z:DP_TEMP_02                ; Knockback forte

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
