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
.export ApplyGenericHeroHit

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
.import Collectibles_Mask, Collectibles_Count, Current_Stage


.import Swarm_Prep_Timer, Swarm_Base_X
.import MiniCrab_Active, MiniCrab_X_Off, MiniCrab_Y

.import Super_Flash_Timer 
.import Screen_Shake_Timer

.import MediumCrab_Pool

.import ClearMiniCrabSwarm

.import Stage_Attacks_Landed, Stage_Damage_Taken

.import CheckAltern8BossCollisions      



;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"
.INCLUDE "Audio.inc"
.INCLUDE "SpecialItems.inc"
.INCLUDE "MediumCrab.inc"
.INCLUDE "ChemicalBoss.inc"
.INCLUDE "BossArena.inc"
.INCLUDE "Altern8Boss.inc"             

;----- Constants ---------------------------------------------------------------
VADER_KNOCKBACK = 12

.segment "RODATA"
; Tabelas de ponteiros 16-bit para iteração limpa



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
        
        JSR CheckMediumCrabsCollisions
        
        ; Checa colisões apenas do Chefe da fase atual
        lda Current_Stage
        cmp #STAGE_2
        beq @CheckBoss2Collisions
        jsr CheckChemicalBossCollisions
        bra @AfterBossCollisions

@CheckBoss2Collisions:
        jsl CheckAltern8BossCollisions  

@AfterBossCollisions:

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
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y
        lda a:MeleeCrabStruct::Facing, y
        eor #$01                        ; Facing 0 (Dir) -> empurra Esq (1); Facing 1 -> Dir (0)
        jmp ApplyGenericHeroHit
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

        rep #$20
        .a16
        inc Stage_Attacks_Landed
        sep #$20
        .a8


        ldy z:DP_ENEMY_STRUCT_PTR       ; Y = Inimigo atingido
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_CRATE
        beq @SkipHUDTargetUpdate        ; Caixa não mostra barra de vida de inimigo no HUD!

        sty HUD_Last_Enemy_Ptr          ; Atualiza alvo no HUD
        lda #1
        STA HUD_Dirty_Flag
        
@SkipHUDTargetUpdate:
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
        sep #$20
        .a8
        lda #ENEMY_BULLET_INACTIVE
        sta a:EnemyBulletStruct::Active, x

        lda a:EnemyBulletStruct::Speed_X, x
        bmi @BalloonLeft
        lda #0                          ; Balão indo p/ direita -> empurra herói p/ direita
        jmp ApplyGenericHeroHit
@BalloonLeft:
        lda #1                          ; Balão indo p/ esquerda -> empurra herói p/ esquerda
        jmp ApplyGenericHeroHit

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

        jsr ClearMiniCrabSwarm

@InitClearMediumCrabs:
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


; =============================================================================
;   ApplyGenericHeroHit
;   Aplica 1 de dano, SFX, HUD, Mosaico e Knockback (normal ou 3-hit Super)
;   Entrada: A = Direção do empurrão (0 = Direita, 1 = Esquerda) | .a8
; =============================================================================
.proc ApplyGenericHeroHit
        STA z:DP_TEMP_02                ; Salva direção do empurrão (0 = Dir, 1 = Esq)
        
        ; --- DEFESA ATIVA (BOTÃO L): Sem dano, sem hitstun e sem Super Knockback ---
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEFENDING
        bne @ApplyRealDamage

        lda #SFX_IRON_HIT               ; Som metálico de defesa
        jsr PlaySFX
        jmp @NormalPush                 ; Aplica apenas o knockback normal (10px)

@ApplyRealDamage:
        rep #$20
        .a16
        inc Stage_Damage_Taken
        sep #$20
        .a8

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
        bne @Survived
        jmp StartHeroDeath

@Survived:
        lda #40
        sta BigHero + BigHeroStruct::HurtTimer
        lda #3
        sta Mosaic_Level

        ; --- Controle de 3 hits seguidos -> Super Knockback ---
        inc BigHero + BigHeroStruct::Consecutive_Hits
        lda BigHero + BigHeroStruct::Consecutive_Hits
        cmp #3
        bcc @NormalPush
        
        ; Durante a batalha do chefe, nao acumula hits para Super Knockback
        lda Boss_Arena_Active
        bne @NormalPush


        stz BigHero + BigHeroStruct::Consecutive_Hits
        lda #32
        sta BigHero + BigHeroStruct::SuperKnock_Timer
        lda z:DP_TEMP_02
        sta BigHero + BigHeroStruct::SuperKnock_Dir
        rts

@NormalPush:
        lda z:DP_TEMP_02
        bne @PushLeft

@PushRight:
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
        bcc @SaveX
        lda z:DP_TEMP_00
        bra @SaveX

@PushLeft:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #SCREEN_LEFT
        sta z:DP_TEMP_00
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #10
        bcc @ClampLeft
        cmp z:DP_TEMP_00
        bcs @SaveX
@ClampLeft:
        lda z:DP_TEMP_00

@SaveX:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts
.endproc


; =============================================================================
;   CheckMediumCrabsCollisions
;   1. Ataques do Heroi (Soco/Arma branca, Arma arremessada, Bala) -> 1-Hit Kill
;   2. Contato do MediumCrab com BigHero -> 1 de dano no Heroi (crab continua!)
; =============================================================================
.proc CheckMediumCrabsCollisions
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@Loop:
        cpx #(MEDIUM_CRAB_POOL_COUNT * 2)
        bcs @DoneAll

        phx
        rep #$20
        .a16
        lda f:MediumCrab_Pool, x
        tay                             ; Y = MediumCrabStruct atual
        sep #$20
        .a8

        lda a:MediumCrabStruct::State, y
        cmp #STATE_WALKING              ; Apenas quicando no chao (MEDIUM_STATE_BOUNCING)
        bne @NextCrab

        ; Calcula AABB do MediumCrab (32x28 incluindo a cabeca)
        rep #$20
        .a16
        lda a:MediumCrabStruct::X_Pos, y
        sta z:DP_TEMP_06_WORD           ; Crab_X1
        clc
        adc #32
        sta z:DP_TEMP_07                ; Crab_X2
        sep #$20
        .a8

        lda a:MediumCrabStruct::Y_Pos, y
        sta z:DP_TEMP_01                ; Crab_Y2
        sec
        sbc #28
        sta z:DP_TEMP_00                ; Crab_Y1

        jsr @CheckWeaponsVsCrab
        lda a:MediumCrabStruct::State, y
        cmp #STATE_WALKING
        bne @NextCrab

        jsr @CheckBulletsVsCrab
        lda a:MediumCrabStruct::State, y
        cmp #STATE_WALKING
        bne @NextCrab

        jsr @CheckCrabVsHero

@NextCrab:
        plx
        inx
        inx
        bra @Loop

@DoneAll:
        plp
        rts

@KillMediumCrab:
        lda #STATE_DYING
        sta a:MediumCrabStruct::State, y
        lda #0
        sta a:MediumCrabStruct::Dying_Timer, y
        rts
@CheckWeaponsVsCrab:
        ldx #0
@WpnLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcc @ContinueWpn
        rts
@ContinueWpn:
        phx
        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tax
        sep #$20
        .a8

        lda a:WeaponStruct::Hitbox_Active, x
        beq @CheckThrownWeapon

        rep #$20
        .a16
        lda a:WeaponStruct::Hitbox_X2, x
        cmp z:DP_TEMP_06_WORD
        bcc @CheckThrown16
        beq @CheckThrown16
        lda a:WeaponStruct::Hitbox_X1, x
        cmp z:DP_TEMP_07
        bcs @CheckThrown16
        sep #$20
        .a8

        lda a:WeaponStruct::Hitbox_Y2, x
        cmp z:DP_TEMP_00
        bcc @CheckThrownWeapon
        beq @CheckThrownWeapon
        lda a:WeaponStruct::Hitbox_Y1, x
        cmp z:DP_TEMP_01
        bcs @CheckThrownWeapon

        lda #0
        sta a:WeaponStruct::Hitbox_Active, x
        lda #SFX_IRON_HIT
        jsr PlaySFX
        jsr @KillMediumCrab
        plx
        rts

@CheckThrown16:
        sep #$20
        .a8
@CheckThrownWeapon:
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_THROWN
        bne @NextWpn

        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_06_WORD
        bcc @NextWpn16
        beq @NextWpn16
        lda a:WeaponStruct::X_Pos, x
        cmp z:DP_TEMP_07
        bcs @NextWpn16
        sep #$20
        .a8

        lda a:WeaponStruct::Y_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_00
        bcc @NextWpn
        beq @NextWpn
        lda a:WeaponStruct::Y_Pos, x
        cmp z:DP_TEMP_01
        bcs @NextWpn

        lda a:WeaponStruct::Speed_X, x
        eor #$FF
        inc a
        sta a:WeaponStruct::Speed_X, x
        lda #$FC
        sta a:WeaponStruct::Speed_Y, x

        lda #SFX_STONE_HIT
        jsr PlaySFX
        jsr @KillMediumCrab
        plx
        rts

@NextWpn16:
        sep #$20
        .a8
@NextWpn:
        plx
        inx
        inx
        jmp @WpnLoop

@CheckBulletsVsCrab:
        ldx #0
@BltLoop:
        cpx #(BULLET_POOL_COUNT * 2)
        bcc @ContinueBlt
        rts
@ContinueBlt:
        phx
        rep #$20
        .a16
        lda a:Bullet_Pool, x
        tax
        sep #$20
        .a8

        lda a:BulletStruct::Active, x
        cmp #BULLET_STATE_ACTIVE
        bne @NextBlt

        rep #$20
        .a16
        lda a:BulletStruct::X_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_06_WORD
        bcc @NextBlt16
        beq @NextBlt16
        lda a:BulletStruct::X_Pos, x
        cmp z:DP_TEMP_07
        bcs @NextBlt16
        sep #$20
        .a8

        lda a:BulletStruct::Y_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_00
        bcc @NextBlt
        beq @NextBlt
        lda a:BulletStruct::Y_Pos, x
        cmp z:DP_TEMP_01
        bcs @NextBlt

        lda #BULLET_STATE_INACTIVE
        sta a:BulletStruct::Active, x
        lda #SFX_WOOD_HIT
        jsr PlaySFX
        jsr @KillMediumCrab
        plx
        rts

@NextBlt16:
        sep #$20
        .a8
@NextBlt:
        plx
        inx
        inx
        bra @BltLoop

@CheckCrabVsHero:
        jsr IsHeroVulnerable
        bcs @HeroSafe

        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        beq @HeroSafe

        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48
        sec
        sbc a:MediumCrabStruct::Base_Ground_Y, y
        bpl @AbsDepth
        eor #$FF
        inc a
@AbsDepth:
        cmp #14
        bcs @HeroSafe

        rep #$20
        .a16
        lda z:DP_TEMP_07
        cmp BigHero + BigHeroStruct::Hurtbox_X1
        bcc @HeroSafe16
        beq @HeroSafe16

        lda z:DP_TEMP_06_WORD
        cmp BigHero + BigHeroStruct::Hurtbox_X2
        bcs @HeroSafe16
        sep #$20
        .a8

        lda z:DP_TEMP_01
        cmp BigHero + BigHeroStruct::Hurtbox_Y1
        bcc @HeroSafe
        beq @HeroSafe

        lda z:DP_TEMP_00
        cmp BigHero + BigHeroStruct::Hurtbox_Y2
        bcs @HeroSafe

        lda #1                          ; Empurra o herói para a esquerda
        jmp ApplyGenericHeroHit

@HeroSafe16:
        sep #$20
        .a8
@HeroSafe:
        rts
.endproc


; =============================================================================
;   CheckChemicalBossCollisions: Pés do robô ($E2/$E4) atropelam o BigHero
; =============================================================================
.proc CheckChemicalBossCollisions
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Boss_Arena_Active
        beq @Exit

        ldx #.loword(ChemicalBoss1)
        jsr CheckSingleBossFootCollision

        ldx #.loword(ChemicalBoss2)
        jsr CheckSingleBossFootCollision

        ; 3. Checa pedras arremessadas contra os 2 robos
        jsr CheckBossRockCollisions

@Exit:
        plp
        rts
.endproc

.proc CheckSingleBossFootCollision
        .a8
        .i16
        lda BigHero + BigHeroStruct::HurtTimer
        bne @NoHit
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        beq @NoHit
        CMP #STATE_DEAD
        BEQ @NoHit
        CMP #STATE_DYING
        beq @NoHit


        ; Só atropela enquanto está perseguindo ativamente (BOSS_STATE_CHASING)
        lda a:ChemicalBossStruct::State, x
        cmp #BOSS_STATE_CHASING
        bne @NoHit

        ; 1. Checa profundidade Z (pés do BigHero em Y+60 vs pés do robô em Y+122)
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::Y_Pos
        and #$00FF
        clc
        adc #60
        sta z:DP_TEMP_06_WORD

        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #122
        sec
        sbc z:DP_TEMP_06_WORD
        bpl @AbsFootZ
        eor #$FFFF
        inc a
@AbsFootZ:
        cmp #10
        bcs @NoHit16

        ; 2. Checa sobreposição horizontal X apenas na largura dos pés (X+18 .. X+46)
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #46
        sta z:DP_TEMP_06_WORD
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #8
        cmp z:DP_TEMP_06_WORD
        bcs @NoHit16

        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #24
        sta z:DP_TEMP_06_WORD
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #18
        cmp z:DP_TEMP_06_WORD
        bcs @NoHit16

        ; 3. Empurra o BigHero para trás em relação ao seu próprio Facing:
        ;    Facing = 0 (Direita) -> EOR #$01 = 1 (Empurra para Esquerda)
        ;    Facing = 1 (Esquerda) -> EOR #$01 = 0 (Empurra para Direita)
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Facing
        eor #$01
        jsr ApplyGenericHeroHit
        rts


@NoHit16:
        sep #$20
        .a8
@NoHit:
        rts
.endproc


; ==============================================================================
; CheckBossRockCollisions: Verifica pedras arremessadas contra os 2 robos
; ==============================================================================
.proc CheckBossRockCollisions
        .a8
        .i16
        ldy #0
@WeaponLoop:
        cpy #(WEAPON_POOL_COUNT * 2)
        bcs @Done

        rep #$20
        .a16
        lda a:Weapon_Pool, y
        sta z:DP_TEMP_06_WORD           ; DP_TEMP_06_WORD = ponteiro da arma
        sep #$20
        .a8

        ldx z:DP_TEMP_06_WORD
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_THROWN
        bne @NextWeapon
        lda a:WeaponStruct::Weapon_ID, x
        cmp #WEAPON_ID_ROCK
        bne @NextWeapon

        phy
        ldx #.loword(ChemicalBoss1)
        jsr CheckSingleBossRockHit
        ldx #.loword(ChemicalBoss2)
        jsr CheckSingleBossRockHit
        ply

@NextWeapon:
        iny
        iny
        bra @WeaponLoop
@Done:
        rts
.endproc

; ==============================================================================
; CheckSingleBossRockHit: Testa pedra (DP_TEMP_06_WORD) contra robo em X
; ==============================================================================
.proc CheckSingleBossRockHit
        .a8
        .i16
        ; Ignora se robo esta inativo, morrendo, morto ou em invulnerabilidade
        lda a:ChemicalBossStruct::State, x
        beq @EarlyExit
        cmp #BOSS_STATE_DYING
        beq @EarlyExit
        cmp #BOSS_STATE_DEAD
        beq @EarlyExit
        lda a:ChemicalBossStruct::Hurt_Timer, x
        beq @CheckHitbox
@EarlyExit:
        rts

@CheckHitbox:
        ; Salva ponteiro do robo em DP_TEMP_08

        ; Salva ponteiro do robo em DP_TEMP_08
        stx z:DP_TEMP_08
        ldy z:DP_TEMP_06_WORD           ; Y = ponteiro da pedra

        ; Checa X (16-bit): (Rock_X + 16 > Boss_X + 8) && (Rock_X < Boss_X + 56)
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        clc
        adc #16
        sta z:DP_TEMP_00
        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #8
        cmp z:DP_TEMP_00
        bcs @NoHit16

        lda a:ChemicalBossStruct::X_Pos, x
        clc
        adc #56
        cmp a:WeaponStruct::X_Pos, y
        bcc @NoHit16
        beq @NoHit16

        ; Checa Y (WeaponStruct::Y_Pos e .byte -> mascara $00FF)
        lda a:WeaponStruct::Y_Pos, y
        and #$00FF
        sta z:DP_TEMP_02                ; z:DP_TEMP_02 = Rock_Y (16-bit limpo)
        clc
        adc #16
        sta z:DP_TEMP_00                ; z:DP_TEMP_00 = Rock_Y + 16

        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #16
        cmp z:DP_TEMP_00
        bcs @NoHit16

        lda a:ChemicalBossStruct::Y_Pos, x
        clc
        adc #124
        cmp z:DP_TEMP_02
        bcc @NoHit16
        beq @NoHit16

        ; --- ACERTOU A PEDRADA! ---
        rep #$20
        .a16
        inc Stage_Attacks_Landed
        sep #$20
        .a8

        sep #$20
        .a8
        ; Faz a pedra quicar para tras e para cima (Speed_X e Speed_Y sao .byte)
        lda #0
        sec
        sbc a:WeaponStruct::Speed_X, y
        sta a:WeaponStruct::Speed_X, y
        lda #$FC
        sta a:WeaponStruct::Speed_Y, y

        ; Som de impacto da pedra
        lda #SFX_STONE_HIT
        jsr PlaySFX

        ; Aplica dano (1 HP por pedrada) e invulnerabilidade
        ldx z:DP_TEMP_08
        lda #BOSS_HURT_DURATION
        sta a:ChemicalBossStruct::Hurt_Timer, x

        lda a:ChemicalBossStruct::HP, x
        sec
        sbc #1
        bcs @StoreHP
        lda #0
@StoreHP:
        sta a:ChemicalBossStruct::HP, x
        bne @NoHit

        ; HP == 0 -> Inicia morte LEGO e deixa o outro robo mais rapido!
        lda #BOSS_STATE_DYING
        sta a:ChemicalBossStruct::State, x
        stz a:ChemicalBossStruct::State_Timer, x
        sep #$20
        .a8

        ; Acelera o outro robo (Speed_Skip = 0)
        cpx #.loword(ChemicalBoss1)
        bne @EnrageBoss1
        stz ChemicalBoss2 + ChemicalBossStruct::Speed_Skip
        rts
@EnrageBoss1:
        stz ChemicalBoss1 + ChemicalBossStruct::Speed_Skip
        rts

@NoHit16:
        sep #$20
        .a8
@NoHit:
        rts
.endproc
