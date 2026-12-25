; -----------------------------------------------------------------------------
;   File: EnemyAI.s
;   Description: Group Tactical AI (TMNT-style Roles) & Enemy Pool Orchestrator
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     AssignEnemyRoles
.export     UpdateAllEnemies
.export     DrawAllActorsSorted        
.export     Enemy_AI_Pool
.export     ForceAllEnemiesResting



;----- Imports -----------------------------------------------------------------
.import     DrawBigHero
.import     BigHero
.import     VaderCrab, DengueCrab, RapaNuiCrab, PennyCrab
.import     MoveMeleeCrab, DrawMeleeCrab
.import     Camera_X
.import     DrawDroppedWeapon
.import     MoveShooterCrab
.import     MoveStomperCrab
.import     Rave_Mode_Active
.import MoveCrateEnemy
;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.INCLUDE    "MemoryMapWRAM.inc"
.INCLUDE    "Weapon2.inc"
.include    "MediumCrab.inc"
.include    "FlyingCrab.s"


.segment "RODATA"
Enemy_AI_Pool:
        .word .loword(VaderCrab)
        .word .loword(DengueCrab)
        .word .loword(RapaNuiCrab)
        .word .loword(PennyCrab)
ENEMY_AI_POOL_COUNT = 4

.segment "BSS"

Sort_Actor_Ptrs:    .res 18             ; 9 ponteiros 16-bit (BigHero + 4 Melee + 4 Medium)
Sort_Actor_Y:       .res 9              ; 9 valores Y_Pos (8-bit)

.segment "CODE"


.proc DrawAllActorsSorted
        php
        sep #$20
        rep #$10
        .a8
        .i16

        phx                             ; Preserva indice X da OAM na PILHA (imune a DP!)

        ; --- 1. Popula os 9 atores (BigHero + 4 Melee + 4 Medium) ---
        rep #$20
        .a16
        lda #.loword(BigHero)
        sta a:Sort_Actor_Ptrs
        lda #.loword(VaderCrab)
        sta a:Sort_Actor_Ptrs + 2
        lda #.loword(DengueCrab)
        sta a:Sort_Actor_Ptrs + 4
        lda #.loword(RapaNuiCrab)
        sta a:Sort_Actor_Ptrs + 6
        lda #.loword(PennyCrab)
        sta a:Sort_Actor_Ptrs + 8
        lda #.loword(MediumCrabA)
        sta a:Sort_Actor_Ptrs + 10
        lda #.loword(MediumCrabB)
        sta a:Sort_Actor_Ptrs + 12
        lda #.loword(MediumCrabC)
        sta a:Sort_Actor_Ptrs + 14
        lda #.loword(MediumCrabD)
        sta a:Sort_Actor_Ptrs + 16
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::Y_Pos
        sta a:Sort_Actor_Y
        lda VaderCrab + MeleeCrabStruct::Y_Pos
        sta a:Sort_Actor_Y + 1
        lda DengueCrab + MeleeCrabStruct::Y_Pos
        sta a:Sort_Actor_Y + 2
        lda RapaNuiCrab + MeleeCrabStruct::Y_Pos
        sta a:Sort_Actor_Y + 3
        lda PennyCrab + MeleeCrabStruct::Y_Pos
        sta a:Sort_Actor_Y + 4

        lda MediumCrabA + MediumCrabStruct::Base_Ground_Y
        sec
        sbc #48
        sta a:Sort_Actor_Y + 5

        lda MediumCrabB + MediumCrabStruct::Base_Ground_Y
        sec
        sbc #48
        sta a:Sort_Actor_Y + 6

        lda MediumCrabC + MediumCrabStruct::Base_Ground_Y
        sec
        sbc #48
        sta a:Sort_Actor_Y + 7

        lda MediumCrabD + MediumCrabStruct::Base_Ground_Y
        sec
        sbc #48
        sta a:Sort_Actor_Y + 8

        ; --- 2. Insertion Sort (9 elementos, ordem DECRESCENTE de Y) ---
        lda #1
        sta z:DP_TEMP_CALC              ; i = 1..8
@SortOuter:
        lda z:DP_TEMP_CALC
        cmp #9
        bcs @RenderSorted

        rep #$20
        .a16
        and #$00FF
        tay                             ; Y = i
        lda a:Sort_Actor_Y, y
        and #$00FF
        sep #$20
        .a8
        sta z:DP_TEMP_00                ; key_Y = Sort_Actor_Y[i]

        rep #$20
        .a16
        tya
        asl
        tax                             ; X = i * 2
        lda a:Sort_Actor_Ptrs, x
        sta z:DP_TEMP_01                ; key_Ptr = Sort_Actor_Ptrs[i]
        sep #$20
        .a8

@SortInner:
        cpy #0
        beq @InsertKey

        lda a:Sort_Actor_Y - 1, y
        cmp z:DP_TEMP_00
        bcs @InsertKey                  ; Ja esta ordenado (Y[j-1] >= key_Y)

        sta a:Sort_Actor_Y, y           ; Move Y[j-1] -> Y[j]

        rep #$20
        .a16
        tya
        asl
        tax                             ; X = j * 2
        lda a:Sort_Actor_Ptrs - 2, x
        sta a:Sort_Actor_Ptrs, x        ; Move Ptr[j-1] -> Ptr[j]
        sep #$20
        .a8

        dey
        bra @SortInner

@InsertKey:
        lda z:DP_TEMP_00
        sta a:Sort_Actor_Y, y

        rep #$20
        .a16
        tya
        asl
        tax
        lda z:DP_TEMP_01
        sta a:Sort_Actor_Ptrs, x
        sep #$20
        .a8

        inc z:DP_TEMP_CALC
        bra @SortOuter

        ; --- 3. Renderiza os 9 atores na ordem ordenada ---
@RenderSorted:
        plx                             ; Restaura indice X da OAM da PILHA!
        ldy #0                          ; Y = indice de renderizacao (0, 2, 4 .. 16)

@RenderLoop:
        cpy #18
        bcs @DoneAll

        phy                             ; Preserva contador do loop na PILHA!
        rep #$20
        .a16
        lda a:Sort_Actor_Ptrs, y
        cmp #.loword(BigHero)
        beq @IsHero

        ; Verifica se o ponteiro pertence ao pool MediumCrab (A, B, C ou D)
        cmp #.loword(MediumCrabA)
        beq @IsMediumCrab
        cmp #.loword(MediumCrabB)
        beq @IsMediumCrab
        cmp #.loword(MediumCrabC)
        beq @IsMediumCrab
        cmp #.loword(MediumCrabD)
        beq @IsMediumCrab

        ; E um MeleeCrab/Chefe: empilha ponteiro e chama DrawMeleeCrab
        pha
        sep #$20
        .a8
        jsr DrawMeleeCrab
        pla
        pla
        bra @NextRender

@IsMediumCrab:
        tay                             ; Y = ponteiro para MediumCrabStruct
        sep #$20
        .a8
        jsr DrawSingleMediumCrab
        bra @NextRender

@IsHero:
        sep #$20
        .a8
        ; Se o heroi estiver armado, desenha a arma equipada logo antes dele na OAM
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @DrawHeroBody

        ; Registra as Armas Equipadas (Iterando sobre Weapon_Pool)
        ldy #0
@CollectWeaponsLoop:
        cpy #(WEAPON_POOL_COUNT * 2)
        bcs @DoneCollectWeapons

        rep #$20
        .a16
        lda a:Weapon_Pool, y
        sta z:DP_TEMP_00                ; Salva ponteiro da WeaponStruct
        sep #$20
        .a8

        phy                             ; Preserva indice do loop de Weapon_Pool
        ldy z:DP_TEMP_00
        jsr CheckAndDrawEquippedWeapon
        ply                             ; Restaura indice do loop de Weapon_Pool

        iny
        iny
        bra @CollectWeaponsLoop

@DoneCollectWeapons:

@DrawHeroBody:
        jsr DrawBigHero

@NextRender:
        ply                             ; Restaura contador do loop da PILHA!
        iny
        iny
        bra @RenderLoop

@DoneAll:
        plp
        rts
.endproc


.proc CheckAndDrawEquippedWeapon
     LDA Rave_Mode_Active
     beq @DrawNormalWeapon
     rts
@DrawNormalWeapon:
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @Skip
        jsr DrawDroppedWeapon
@Skip:
        rts
.endproc

; =============================================================================
;   UpdateAllEnemies
;   Executa AssignEnemyRoles + MoveMeleeCrab para todos os inimigos da tabela
; =============================================================================
.proc UpdateAllEnemies
        php
        sep #$20
        rep #$10
        .a8
        .i16

        jsr AssignEnemyRoles

        ldy #0
@MoveLoop:
        cpy #(ENEMY_AI_POOL_COUNT * 2)
        bcs @DoneMove

        phy
        rep #$20
        .a16
        LDA a:Enemy_AI_Pool, y
        TAX                             ; X = ponteiro para checar Enemy_Type
        pha                             ; Passa ponteiro da struct via pilha (3,s)
        sep #$20
        .a8
        
        LDA a:MeleeCrabStruct::Enemy_Type, x
        cmp #ENEMY_TYPE_PENNY
        beq @CallShooter
        cmp #ENEMY_TYPE_RAPA
        BEQ @CallStomper
        CMP #ENEMY_TYPE_DENGUE_FLYING
        BEQ @CallFlying
        cmp #ENEMY_TYPE_CRATE
        beq @CallCrate

        
        JSR MoveMeleeCrab
        bra @AfterMove

@CallShooter:
        JSR MoveShooterCrab
        bra @AfterMove

@CallStomper:
        JSR MoveStomperCrab
        bra @AfterMove

@CallFlying:
        JSR MoveFlyingCrab
        bra @AfterMove

@CallCrate:
        JSR MoveCrateEnemy
        bra @AfterMove

@AfterMove:
        pla
        pla
        ply

        iny
        iny
        bra @MoveLoop

@DoneMove:
        plp
        rts
.endproc

; =============================================================================
;   AssignEnemyRoles (Estilo TMNT: Turtles in Time - Estavel e Relativo a Camera)
; =============================================================================
.proc AssignEnemyRoles
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz AI_Role_Counter

        ldy #0
@RoleLoop:
        cpy #(ENEMY_AI_POOL_COUNT * 2)
        bcs @DoneRoles

        phy
        rep #$20
        .a16
        lda a:Enemy_AI_Pool, y
        tax                             ; X = Ponteiro 16-bit para MeleeCrabStruct
        sep #$20
        .a8
        jsr @ProcessEnemy
        ply

        iny
        iny
        bra @RoleLoop

@DoneRoles:
        plp
        rts

; -----------------------------------------------------------------------------
; Processa 1 inimigo (X = ponteiro para MeleeCrabStruct)
; -----------------------------------------------------------------------------
@ProcessEnemy:
        sep #$20
        .a8
        lda a:MeleeCrabStruct::State, x
        cmp #STATE_DEAD
        beq @SkipEnemy
        cmp #STATE_DYING
        beq @SkipEnemy
        cmp #STATE_PRE_SPAWN
        beq @SkipEnemy
        cmp #STATE_SPAWNING
        beq @SkipEnemy
        bra @ActiveEnemy

@SkipEnemy:
        rts

@ActiveEnemy:
        ; Voadores, Atiradores e Stompers nao ocupam papeis de cerco corpo-a-corpo (0..3)
        lda a:MeleeCrabStruct::Enemy_Type, x
        cmp #ENEMY_TYPE_PENNY
        beq @SkipRoleAssign
        cmp #ENEMY_TYPE_RAPA
        beq @SkipRoleAssign
        CMP #ENEMY_TYPE_DENGUE_FLYING
        beq @SkipRoleAssign
        cmp #ENEMY_TYPE_CRATE
        bne @AssignMeleeRole

@SkipRoleAssign:
        rts
@AssignMeleeRole:
        ; Atribui o papel atual (0, 1, 2 ou 3) e incrementa o contador
        lda AI_Role_Counter
        sta a:MeleeCrabStruct::Attack_Sector, x
        inc AI_Role_Counter

        ; Se o heroi esta dando a estrela (STATE_DODGING), congela o alvo
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        bne @UpdateEnemyTargets
        rts

@UpdateEnemyTargets:
        ; Verifica em qual lado do Heroi este inimigo esta (0 = Esq, 1 = Dir)
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, x
        clc
        adc #24                         ; Centro do caranguejo (48 / 2)
        cmp z:DP_HERO_CENTER_X
        sep #$20
        .a8
        bcs @IsRight
        stz AI_Current_Side             ; 0 = Esquerda
        bra @CheckRole
@IsRight:
        lda #1
        sta AI_Current_Side             ; 1 = Direita

@CheckRole:
        lda a:MeleeCrabStruct::Attack_Sector, x
        beq @DoRole0
        cmp #1
        beq @DoRole1
        cmp #2
        bne @NotRole2
        jmp @DoRole2
@NotRole2:
        jmp @DoRole3

; --- PAPEL 0: Atacante Principal (mantem o lado atual sem dar a volta a toa) ---
@DoRole0:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, x
        clc
        adc #24
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @AbsDistRole0
        eor #$FFFF
        inc a
@AbsDistRole0:
        cmp #150
        sep #$20
        .a8
        bcc @KeepOrValidateRole0Side

        lda AI_Current_Side
        sta AI_Role0_Side

@KeepOrValidateRole0Side:
        lda AI_Role0_Side
        bne @CheckRole0RightSpace

@CheckRole0LeftSpace:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #68
        sep #$20
        .a8
        bcs @SetAttackLeft
        lda #1
        sta AI_Role0_Side
        bra @SetAttackRight

@CheckRole0RightSpace:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #188
        sep #$20
        .a8
        bcc @SetAttackRight
        stz AI_Role0_Side
        bra @SetAttackLeft

; --- PAPEL 1: Atacante Secundario (sempre lado oposto ao Papel 0) ---
@DoRole1:
        lda AI_Role0_Side
        beq @SetAttackRight
        bra @SetAttackLeft

@SetAttackRight:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #36
        jsr @ClampCamX
        sta a:MeleeCrabStruct::Target_Attack_X, x
        bra @SetAttackY

@SetAttackLeft:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #68
        bcs @ClampAttackLeftX
        lda #0
@ClampAttackLeftX:
        jsr @ClampCamX
        sta a:MeleeCrabStruct::Target_Attack_X, x

@SetAttackY:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        sta a:MeleeCrabStruct::Target_Attack_Y, x
        rts

; --- PAPEL 2: Espera Afastado Lado A ---
@DoRole2:
        lda AI_Current_Side
        sta AI_Role2_Side
        beq @TryWaitLeft2
        bra @TryWaitRight2

; --- PAPEL 3: Espera Afastado Lado B (tenta lado oposto ao Papel 2) ---
@DoRole3:
        lda AI_Role2_Side
        beq @TryWaitRight3
        bra @TryWaitLeft3

@TryWaitLeft2:
        jsr @HasLeftSpace
        bcs @SetWaitLeft
        lda #1
        sta AI_Role2_Side
        bra @SetWaitRight

@TryWaitLeft3:
        jsr @HasLeftSpace
        bcs @SetWaitLeft
        bra @SetWaitRight

@TryWaitRight2:
        jsr @HasRightSpace
        bcs @SetWaitRight
        stz AI_Role2_Side
        bra @SetWaitLeft

@TryWaitRight3:
        jsr @HasRightSpace
        bcs @SetWaitRight
        bra @SetWaitLeft

; --- Helper: Carry = 1 se (BigHero.X - Camera_X) >= 104 ---
@HasLeftSpace:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #104
        sep #$20
        .a8
        rts

; --- Helper: Carry = 1 se (BigHero.X - Camera_X) < 112 ---
@HasRightSpace:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #112
        sep #$20
        .a8
        bcs @NoRightSpace
        sec
        rts
@NoRightSpace:
        clc
        rts

; --- Define alvo de espera a DIREITA ---
@SetWaitRight:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #110
        jsr @ClampCamX
        sta a:MeleeCrabStruct::Target_Attack_X, x

        sep #$20
        .a8
        lda a:MeleeCrabStruct::Attack_Sector, x
        cmp #3
        beq @WaitRightRole3Y
        lda BigHero + BigHeroStruct::Y_Pos
        sec
        sbc #20
        bra @ClampAndStoreWaitY
@WaitRightRole3Y:
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #20
        bra @ClampAndStoreWaitY

; --- Define alvo de espera a ESQUERDA ---
@SetWaitLeft:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #158
        bcs @ClampWaitLeft
        lda #0
@ClampWaitLeft:
        jsr @ClampCamX
        sta a:MeleeCrabStruct::Target_Attack_X, x

        sep #$20
        .a8
        lda a:MeleeCrabStruct::Attack_Sector, x
        cmp #3
        beq @WaitLeftRole3Y
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #20
        bra @ClampAndStoreWaitY
@WaitLeftRole3Y:
        lda BigHero + BigHeroStruct::Y_Pos
        sec
        sbc #20

@ClampAndStoreWaitY:
        cmp #STREET_TOP_Y
        bcs @CheckBotY
        lda #STREET_TOP_Y
@CheckBotY:
        cmp #STREET_BOTTOM_Y
        bcc @StoreWaitY
        lda #STREET_BOTTOM_Y
@StoreWaitY:
        sta a:MeleeCrabStruct::Target_Attack_Y, x
        rts

; --- Trava X dentro da camera visivel (.a16 garantido na entrada e saida) ---
@ClampCamX:
        .a16
        phy
        tay

        tya
        sec
        sbc Camera_X
        bcc @ForceMinCam
        cmp #8
        bcs @CheckMaxCam
@ForceMinCam:
        lda Camera_X
        clc
        adc #8
        ply
        rts

@CheckMaxCam:
        cmp #200
        bcc @CamOk
        lda Camera_X
        clc
        adc #200
        ply
        rts

@CamOk:
        tya
        ply
        rts
.endproc

; =============================================================================
;   ForceAllEnemiesResting
;   Coloca todos os inimigos vivos do Enemy_AI_Pool em STATE_RESTING (durante Super)
; =============================================================================
.proc ForceAllEnemiesResting
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldy #0
@Loop:
        cpy #(ENEMY_AI_POOL_COUNT * 2)
        bcs @Done

        rep #$20
        .a16
        lda a:Enemy_AI_Pool, y
        tax                             ; X = ponteiro 16-bit para MeleeCrabStruct
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, x
        beq @Next                       ; STATE_INACTIVE (0)
        cmp #STATE_DEAD
        beq @Next
        cmp #STATE_DYING
        beq @Next
        cmp #STATE_PRE_SPAWN
        beq @Next
        cmp #STATE_SPAWNING
        beq @Next

        lda #STATE_RESTING
        sta a:MeleeCrabStruct::State, x
        stz a:MeleeCrabStruct::Anim_Timer, x
        stz a:MeleeCrabStruct::Anim_Frame, x

@Next:
        iny
        iny
        bra @Loop

@Done:
        plp
        rts
.endproc
