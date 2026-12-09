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
.export     DrawAllEnemies
.export     DrawAllActorsSorted        
.export     Enemy_AI_Pool


;----- Imports -----------------------------------------------------------------
.import     DrawBigHero
.import     BigHero
.import     VaderCrab, DengueCrab, RapaNuiCrab, PennyCrab
.import     MoveMeleeCrab, DrawMeleeCrab
.import     Camera_X
.import     WeaponA, WeaponB, WeaponC, WeaponD, WeaponE
.import     DrawDroppedWeapon
.import     MoveShooterCrab
.import     MoveStomperCrab

;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.INCLUDE    "MemoryMapWRAM.inc"


.segment "RODATA"
Enemy_AI_Pool:
        .word .loword(VaderCrab)
        .word .loword(DengueCrab)
        .word .loword(RapaNuiCrab)
        .word .loword(PennyCrab)
ENEMY_AI_POOL_COUNT = 4

.segment "BSS"
Sort_Actor_Ptrs:    .res 10             ; 5 ponteiros 16-bit (BigHero + 4 inimigos)
Sort_Actor_Y:       .res 5              ; 5 valores Y_Pos (8-bit)


.segment "CODE"


.proc DrawAllActorsSorted
        php
        sep #$20
        rep #$10
        .a8
        .i16

        phx                             ; Preserva índice X da OAM na PILHA (imune a DP!)

        ; --- 1. Popula os 5 atores ---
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

        ; --- 2. Insertion Sort (5 elementos, ordem DECRESCENTE de Y) ---
        lda #1
        sta z:DP_TEMP_CALC                ; i = 1..4
@SortOuter:
        lda z:DP_TEMP_CALC
        cmp #5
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
        bcs @InsertKey                  ; Já está ordenado (Y[j-1] >= key_Y)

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

        ; --- 3. Renderiza os 5 atores na ordem ordenada ---
@RenderSorted:
        plx                             ; Restaura índice X da OAM da PILHA!
        ldy #0                          ; Y = índice de renderização (0, 2, 4, 6, 8)

@RenderLoop:
        cpy #10
        bcs @DoneAll

        phy                             ; Preserva contador do loop na PILHA!
        rep #$20
        .a16
        lda a:Sort_Actor_Ptrs, y
        cmp #.loword(BigHero)
        beq @IsHero

        ; É um inimigo: empilha ponteiro e chama DrawMeleeCrab
        pha
        sep #$20
        .a8
        jsr DrawMeleeCrab
        pla
        pla
        bra @NextRender

@IsHero:
        sep #$20
        .a8
        ; Se o herói estiver armado, desenha a arma equipada logo antes dele na OAM
        ; Assim ela fica na frente do BigHero, mas atrás de inimigos com Y maior!
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @DrawHeroBody

        ; Localiza a struct da arma equipada (WeaponA..E) e chama DrawDroppedWeapon
        ldy #.loword(WeaponA)
        jsr CheckAndDrawEquippedWeapon
        ldy #.loword(WeaponB)
        jsr CheckAndDrawEquippedWeapon
        ldy #.loword(WeaponC)
        jsr CheckAndDrawEquippedWeapon
        ldy #.loword(WeaponD)
        jsr CheckAndDrawEquippedWeapon
        ldy #.loword(WeaponE)
        jsr CheckAndDrawEquippedWeapon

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
        beq @CallStomper
        
        JSR MoveMeleeCrab
        bra @AfterMove

@CallShooter:
        JSR MoveShooterCrab
        bra @AfterMove

@CallStomper:
        JSR MoveStomperCrab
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
;   DrawAllEnemies
;   Renderiza todos os inimigos da tabela via DrawMeleeCrab (preserva X da OAM)
; =============================================================================
.proc DrawAllEnemies
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldy #0
@DrawLoop:
        cpy #(ENEMY_AI_POOL_COUNT * 2)
        bcs @DoneDraw

        phy
        rep #$20
        .a16
        lda a:Enemy_AI_Pool, y
        pha                             ; Passa ponteiro da struct via pilha (3,s)
        sep #$20
        .a8
        jsr DrawMeleeCrab
        pla
        pla
        ply

        iny
        iny
        bra @DrawLoop

@DoneDraw:
        plp
        rts
.endproc

; =============================================================================
;   AssignEnemyRoles (Estilo TMNT: Turtles in Time - Estável e Relativo à Câmera)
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
        ; Atiradores e Stompers não ocupam papéis de cerco corpo-a-corpo (0..3)
        lda a:MeleeCrabStruct::Enemy_Type, x
        cmp #ENEMY_TYPE_PENNY
        beq @SkipRoleAssign
        cmp #ENEMY_TYPE_RAPA
        bne @AssignMeleeRole
@SkipRoleAssign:
            rts
@AssignMeleeRole:
        ; Atribui o papel atual (0, 1, 2 ou 3) e incrementa o contador
        lda AI_Role_Counter
        sta a:MeleeCrabStruct::Attack_Sector, x
        inc AI_Role_Counter

        ; Se o herói está dando a estrela (STATE_DODGING), congela o alvo
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        bne @UpdateEnemyTargets
        rts

@UpdateEnemyTargets:
        ; Verifica em qual lado do Herói este inimigo está (0 = Esq, 1 = Dir)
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

; --- PAPEL 0: Atacante Principal (mantém o lado atual sem dar a volta à toa) ---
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

; --- PAPEL 1: Atacante Secundário (sempre lado oposto ao Papel 0) ---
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

; --- Define alvo de espera à DIREITA ---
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

; --- Define alvo de espera à ESQUERDA ---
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

; --- Trava X dentro da câmera visível (.a16 garantido na entrada e saída) ---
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