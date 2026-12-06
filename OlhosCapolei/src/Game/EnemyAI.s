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

;----- Imports -----------------------------------------------------------------
.import     BigHero
.import     VaderCrab, DengueCrab, RapaNuiCrab, PennyCrab
.import     MoveMeleeCrab, DrawMeleeCrab
.import     Camera_X

;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"

.segment "RODATA"
Enemy_AI_Pool:
        .word .loword(VaderCrab)
        .word .loword(DengueCrab)
        .word .loword(RapaNuiCrab)
        .word .loword(PennyCrab)
ENEMY_AI_POOL_COUNT = 4

.segment "CODE"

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
        lda a:Enemy_AI_Pool, y
        pha                             ; Passa ponteiro da struct via pilha (3,s)
        sep #$20
        .a8
        jsr MoveMeleeCrab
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