; -----------------------------------------------------------------------------
;   File: Main.s (Edicão Elegante & Otimizada - Pipeline de Auto-polling)
;   Description: Displays a sprite movable with the dpad
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     ResetHandler        
.export     NMIHandler
;-------------------------------------------------------------------------------

;----- Assembler Directives ----------------------------------------------------
.p816                           ; Habilita o conjunto de instrucões do 65816
;-------------------------------------------------------------------------------

;----- Includes ----------------------------------------------------------------
.include "Assets.inc"
.include "GameConstants.inc"
.include "Init.inc"
.include "InitSNES.inc"
.include "Input.inc"
.include "Joypad.inc"
.include "MemoryMapWRAM.inc"
.include "PPU.inc"
.include "Registers.inc"
.INCLUDE "BigHero.inc"
.include "MeleeCrab.inc"
.INCLUDE "Weapon2.inc"
.INCLUDE "Bullet.inc"
.INCLUDE "Util.inc"
.include "Stage.inc"

;-------------------------------------------------------------------------------


VADER_KNOCKBACK = 12


.segment "CODE"
;-------------------------------------------------------------------------------
;   PONTO DE ENTRADA DO SISTEMA (Boot seguro em Hardware Real)
;-------------------------------------------------------------------------------
.proc   ResetHandler
        sei                     ; Desabilita interrupcões de hardware
        cld                     ; Desativa modo decimal binário (Crítico para Everdrive)
        clc
        xce                     ; Transiciona o 65816 para Modo Nativo

        jmp   _ResetAlign       ; Sincroniza o Program Bank Register (K) para $00
        
_ResetAlign:
        rep #$10                ; Índices X/Y travados em 16-bit (.i16)
        sep #$20                ; Acumulador A travado em 8-bit (.a8)
        
        lda #$8f                ; Forca V-Blank imediato (Desliga a tela)
        sta INIDISP
        stz NMITIMEN            ; Garante NMI desligado durante limpezas
        
        ldx #$1fff              ; Aponta a Pilha para o topo da página espelho
        txs

        jsr ClearProjectilePool 
        jsr ClearRegisters
        jsr ClearVRAM
        jsr ClearCGRAM
        jsr ClearOAMRAM
        jsr InitDemo            ; Executa inicializacão customizada e ativa PPU

        
        ; --- ENTRADA EM AMBIENTE DE EXECUcÃO REAL ---
        lda #$81                ; ◄ AUTO-POLLING LIGADO: Habilita NMI ($80) + Auto-read ($01)
        sta NMITIMEN
        cli                     ; Corta a trava global de interrupcões da CPU


        stz Game_State                  ; Começa no Menu (GAME_STATE_MENU)
        stz Current_Stage               ; Fase 1 selecionada por padrão
        jsr InitMenuScreen              ; Prepara a tela do menu


        jmp GameLoop            
.endproc
;-------------------------------------------------------------------------------

; -------------------------------------------------------------------------------
;   ENGINE GAME LOOP (Pipeline Limpo de Alta Performance)
; -------------------------------------------------------------------------------
.proc   GameLoop
        wai                     

        ; === INCREMENTA O CONTADOR GLOBAL DE FRAMES ===
        inc FrameCounter

        ; 1. INPUT PIPELINE
        JSR ReadJoypad1 

        lda Game_State
        cmp #GAME_STATE_MENU
        bne @RunGameplay
        jsr UpdateMenu
        jmp GameLoop

@RunGameplay:

        ;Atualiza o chao com parlax
        jsr UpdateFloorHDMA

        ; =====================================================================
        ; A. SE O HERÓI MORREU (STATE_DEAD): CONGELA A TELA E MOSTRA GAME OVER
        ; =====================================================================
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        bne @CheckHeroDyingSlowMo

        ; Pede ao NMI para escrever "GAME OVER" no BG3 apenas uma vez
        lda GameOver_Shown
        bne @WaitStartOnGameOver
        lda #1
        sta GameOver_Shown
        sta HUD_Dirty_Flag

@WaitStartOnGameOver:
        jsr UpdateGameOverMosaic
        
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON               ; Se apertar START no Game Over, volta ao menu
        sep #$20
        .a8
        beq @FreezeScreen
        stz Game_State                  ; Volta para GAME_STATE_MENU
        jsr InitMenuScreen
        jmp GameLoop

@FreezeScreen:
        jmp GameLoop                    ; Congela a ação (o wai no topo espera o NMI)

        ; =====================================================================
        ; B. SE O HERÓI ESTÁ MORRENDO (STATE_DYING): CÂMERA LENTA (1/4 VELOCIDADE)
        ; =====================================================================
@CheckHeroDyingSlowMo:
        cmp #STATE_DYING
        bne @NormalGameSpeed

        inc SlowMo_Counter
        lda SlowMo_Counter
        and #%00000011                  ; Só executa a lógica a cada 4 frames
        beq @NormalGameSpeed
        jmp GameLoop

        ; =====================================================================
        ; C. FLUXO NORMAL DO JOGO (Todas as suas rotinas originais intocadas)
        ; =====================================================================
@NormalGameSpeed:
        ; 1.5 DIRETOR DE FASE (Spawna rachaduras conforme Camera_X avança)
        JSR UpdateStageDirector

NaoRespawn:
        ; 2. SESSÃO DE FÍSICA E MOVIMENTAÇÃO
        JSR MoveBigHero
        jsr UpdateHitMosaic

        ; Atualiza a posição central do herói (X em 16-bit, Y em 8-bit)
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        CLC
        adc #16
        sta z:DP_HERO_CENTER_X          ; DP_TEMP_06_WORD (2 bytes) = Screen_X do herói!
        sep #$20
        .a8

        LDA BigHero + BigHeroStruct::Y_Pos
        clc
        adc #32
        STA z:DP_HERO_CENTER_Y

        ; ---------------------------------------------------------
        ; 3. IA E MOVIMENTAÇÃO DOS INIMIGOS (ESTILO TMNT)
        ; ---------------------------------------------------------
        jsr AssignEnemyRoles

        ; --- Inimigo 1: VaderCrab ---
        pea .loword(VaderCrab)
        jsr MoveMeleeCrab
        ply

        ; --- Inimigo 2: DengueCrab ---
        pea .loword(DengueCrab)
        jsr MoveMeleeCrab
        ply

        ; --- Inimigo 3: RapaNuiCrab ---
        pea .loword(RapaNuiCrab)
        jsr MoveMeleeCrab
        ply

        ; --- Inimigo 4: PennyCrab ---
        pea .loword(PennyCrab)
        jsr MoveMeleeCrab
        ply




        ldy #.loword(WeaponA)
        jsr UpdateProjectiles
        
        ldy #.loword(WeaponB)
        jsr UpdateProjectiles

        ldy #.loword(WeaponC)
        jsr UpdateProjectiles

        ldy #.loword(WeaponD)
        jsr UpdateProjectiles
 
        ldy #.loword(WeaponE)
        jsr UpdateProjectiles

        jsr MoveBullet
        jsr MoveBullet2

        ; 3. FILTRO DE COLISÕES & REGRAS DE GAMEPLAY
        jsr ApplyEdgeCollisions

        ; --- DETECÇÃO DE DANO AO HERÓI PARAMETRIZADA VIA PILHA ---
        pea .loword(VaderCrab)
        jsr ApplyDamageToHero
        ply                             ; Limpa 2 bytes da pilha

        pea .loword(DengueCrab)
        jsr ApplyDamageToHero
        ply                             ; Limpa 2 bytes da pilha

        pea .loword(RapaNuiCrab)
        jsr ApplyDamageToHero
        ply                             ; Limpa 2 bytes da pilha

        pea .loword(PennyCrab)
        jsr ApplyDamageToHero
        ply                             ; Limpa 2 bytes da pilha

        ; === TESTES CONTRA O VADERCRAB ===
        ldy #.loword(VaderCrab)
        sty z:DP_ENEMY_STRUCT_PTR       ; Salva o alvo atual na Direct Page!
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyWeaponCollisions
        .endrepeat
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyMeleeWeaponCollisions
        .endrepeat

        pea .loword(VaderCrab)
        jsr ApplyBulletCollisions
        ply
        pea .loword(VaderCrab)
        jsr ApplyBullet2Collisions
        ply

        ; === TESTES CONTRA O DENGUECRAB ===
        ldy #.loword(DengueCrab)
        sty z:DP_ENEMY_STRUCT_PTR       ; Muda o alvo atual na Direct Page!
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyWeaponCollisions
        .endrepeat
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyMeleeWeaponCollisions
        .endrepeat

        pea .loword(DengueCrab)
        jsr ApplyBulletCollisions
        ply
        pea .loword(DengueCrab)
        jsr ApplyBullet2Collisions
        ply

        ; === TESTES CONTRA O RAPANUICRAB ===
        LDY #.loword(RapaNuiCrab)
        sty z:DP_ENEMY_STRUCT_PTR       ; Muda o alvo atual na Direct Page!
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyWeaponCollisions
        .endrepeat
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyMeleeWeaponCollisions
        .endrepeat

        pea .loword(RapaNuiCrab)
        jsr ApplyBulletCollisions
        ply
        pea .loword(RapaNuiCrab)
        jsr ApplyBullet2Collisions
        ply

        ; === TESTES CONTRA O PENNYCRAB ===
        LDY #.loword(PennyCrab)
        sty z:DP_ENEMY_STRUCT_PTR       ; Muda o alvo atual na Direct Page!
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyWeaponCollisions
        .endrepeat
        
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyMeleeWeaponCollisions
        .endrepeat

        pea .loword(PennyCrab)
        jsr ApplyBulletCollisions
        ply
        pea .loword(PennyCrab)
        jsr ApplyBullet2Collisions
        ply

        ; 4. SISTEMA DE RENDERIZAÇÃO FINAL
        ldx #$0000     

        

        jsr DrawBullet
        jsr DrawBullet2

        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq DrawHeroOverWeapons
        bra Draweapons

DrawHeroOverWeapons:  
        jsr DrawBigHero          
        bra Draweapons

Draweapons:
        ldy #.loword(WeaponA)
        jsr DrawDroppedWeapon     
        
        ldy #.loword(WeaponB)
        jsr DrawDroppedWeapon     

        ldy #.loword(WeaponC)
        jsr DrawDroppedWeapon     

        ldy #.loword(WeaponD)
        jsr DrawDroppedWeapon     

        ldy #.loword(WeaponE)
        jsr DrawDroppedWeapon     

        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq Finish

        jsr DrawBigHero          
        
Finish:
        ; --- RENDERIZAÇÃO DO VADERCRAB ---
        pea .loword(VaderCrab)
        jsr DrawMeleeCrab
        ply

        ; --- RENDERIZAÇÃO DO DENGUECRAB ---
        pea .loword(DengueCrab)
        jsr DrawMeleeCrab
        ply

        ; --- RENDERIZAÇÃO DO RAPANUICRAB ---
        pea .loword(RapaNuiCrab)
        jsr DrawMeleeCrab
        ply

        ; --- RENDERIZAÇÃO DO RAPANUICRAB ---
        pea .loword(PennyCrab)
        jsr DrawMeleeCrab
        ply



        JSR DrawHUDPortraits            ; Mostra os retratos lá em cima na OAM

@LimpezaFantasmas:
        cpx #512                        ; Chegou no fim da tabela de 128 sprites?
        bcs @TerminouLimpeza
        
        inx                             ; Pula o X (Byte 0)
        lda #$E0                        ; Coordenada Y inválida (Esconde o sprite fora da tela)
        sta OAMMIRROR, x
        inx                             ; Pula o Y (Byte 1)
        inx                             ; Pula o Tile ID (Byte 2)
        inx                             ; Pula os Atributos (Byte 3)
        bra @LimpezaFantasmas

@TerminouLimpeza:
        jmp GameLoop
.endproc
;-------------------------------------------------------------------------------
;   ApplyBulletCollisions (Leitura de Direct Page Direta)
;-------------------------------------------------------------------------------
.proc ApplyBulletCollisions
        lda Bullet + BulletStruct::Active
        cmp #BULLET_STATE_ACTIVE
        beq @CheckVaderVulnerable
        rts

@CheckVaderVulnerable:
        ldy z:DP_ENEMY_STRUCT_PTR       ; Y = Inimigo ativo
        
        ; --- FILTRO: Ignora se State >= STATE_DYING (6, 7, 8 ou 9) ---
        lda MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @NoCollision                ; Se estiver morrendo, morto, pulando ou na rachadura, sai!

        lda MeleeCrabStruct::HurtTimer, y
        beq @StartAABB
        rts

@StartAABB:
        ldy z:DP_ENEMY_STRUCT_PTR       

        ; --- EIXO X EM 16-BIT COMPLETO ---
        rep #$20
        .a16
        lda Bullet + BulletStruct::X_Pos
        clc
        adc #16                 
        cmp MeleeCrabStruct::Hurtbox_X1, y
        bcc @NoCollision16
        beq @NoCollision16

        lda Bullet + BulletStruct::X_Pos
        cmp MeleeCrabStruct::Hurtbox_X2, y
        bcs @NoCollision16

        ; --- VOLTA PARA 8-BIT PARA O EIXO Y ---
        sep #$20
        .a8
        lda Bullet + BulletStruct::Y_Pos
        clc
        adc #16                 
        cmp MeleeCrabStruct::Hurtbox_Y1, y
        bcc @NoCollision
        beq @NoCollision

        lda Bullet + BulletStruct::Y_Pos
        cmp MeleeCrabStruct::Hurtbox_Y2, y
        bcs @NoCollision

        ; =====================================================================
        ; IMPACTO CONFIRMADO (Bullet)
        ; =====================================================================
        lda #BULLET_STATE_INACTIVE
        sta Bullet + BulletStruct::Active

        lda #30
        sta z:DP_TEMP_00                ; HurtTimer = 30
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #VADER_KNOCKBACK
        sta z:DP_TEMP_02                ; Knockback = 12

        ; Speed_X já é positivo (Direita) ou negativo (Esquerda)!
        lda Bullet + BulletStruct::Speed_X
        sta z:DP_TEMP_03                ; Direção direta pelo sinal do Speed_X

        JSR ApplyEnemyHit
        rts

@NoCollision16:
        sep #$20
        .a8
@NoCollision:
        rts
.endproc
.proc ApplyBullet2Collisions
        lda Bullet2 + BulletStruct::Active
        cmp #BULLET_STATE_ACTIVE
        beq @CheckVaderVulnerable
        rts

@CheckVaderVulnerable:
        ldy z:DP_ENEMY_STRUCT_PTR       ; Y = Inimigo ativo
        
        ; --- FILTRO: Ignora se State >= STATE_DYING (6, 7, 8 ou 9) ---
        lda MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @NoCollision                ; Se estiver morrendo, morto, pulando ou na rachadura, sai!

        lda MeleeCrabStruct::HurtTimer, y
        beq @StartAABB
        rts

@StartAABB:
        ldy z:DP_ENEMY_STRUCT_PTR       

        ; --- EIXO X EM 16-BIT COMPLETO ---
        rep #$20
        .a16
        lda Bullet2 + BulletStruct::X_Pos
        clc
        adc #16                 
        cmp MeleeCrabStruct::Hurtbox_X1, y
        bcc @NoCollision16
        beq @NoCollision16

        lda Bullet2 + BulletStruct::X_Pos
        cmp MeleeCrabStruct::Hurtbox_X2, y
        bcs @NoCollision16

        ; --- VOLTA PARA 8-BIT PARA O EIXO Y ---
        sep #$20
        .a8
        lda Bullet2 + BulletStruct::Y_Pos
        clc
        adc #16                 
        cmp MeleeCrabStruct::Hurtbox_Y1, y
        bcc @NoCollision
        beq @NoCollision

        lda Bullet2 + BulletStruct::Y_Pos
        cmp MeleeCrabStruct::Hurtbox_Y2, y
        bcs @NoCollision

        ; =====================================================================
        ; IMPACTO CONFIRMADO (Bullet 2)
        ; =====================================================================
        lda #BULLET_STATE_INACTIVE
        sta Bullet2 + BulletStruct::Active

        lda #30
        sta z:DP_TEMP_00                ; HurtTimer = 30
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #VADER_KNOCKBACK
        sta z:DP_TEMP_02                ; Knockback = 12

        ; Speed_X já é positivo (Direita) ou negativo (Esquerda)!
        lda Bullet2 + BulletStruct::Speed_X
        sta z:DP_TEMP_03                ; Direção direta pelo sinal do Speed_X

        JSR ApplyEnemyHit
        rts

@NoCollision16:
        sep #$20
        .a8
@NoCollision:
        rts
.endproc


.proc ApplyWeaponCollisions
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_THROWN
        beq @CheckVaderVulnerable
        rts

@CheckVaderVulnerable:
        sty z:DP_WEAPON_POOL_PTR        ; Preserva Y da arma
        ldy z:DP_ENEMY_STRUCT_PTR       ; Carrega o inimigo atual
        
        ; --- FILTRO: Ignora se State >= STATE_DYING ---
        lda MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @EnemyDeadOrDying

        lda MeleeCrabStruct::HurtTimer, y
        beq @StartAABB

@EnemyDeadOrDying:
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma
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
        lda #30
        sta z:DP_TEMP_00                ; HurtTimer = 30
        lda #1
        sta z:DP_TEMP_01                ; Dano = 1
        lda #VADER_KNOCKBACK
        sta z:DP_TEMP_02                ; Knockback = 12

        ; Speed_X já tem o sinal da direção do arremesso!
        lda a:WeaponStruct::Speed_X, y
        sta z:DP_TEMP_03                ; Salva direção antes do ricochete

        jsr ApplyEnemyHit

        ; Restaura Y da arma e aplica o ricochete usando z:DP_TEMP_03 (Speed_X original)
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


;-------------------------------------------------------------------------------
;   ApplyMeleeWeaponCollisions (Leitura de Direct Page Direta)
;   Entrada: Y = Endereco absoluto do slot da Arma
;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   ApplyMeleeWeaponCollisions (Correção de Knockback com Restauro de Contexto)
;-------------------------------------------------------------------------------
.proc ApplyMeleeWeaponCollisions
MeleeStart:
        lda a:WeaponStruct::Hitbox_Active, y
        bne @CheckVaderVulnerable                
        rts

@CheckVaderVulnerable:
        sty z:DP_WEAPON_POOL_PTR        ; Preserva Y da arma
        ldy z:DP_ENEMY_STRUCT_PTR       ; Carrega o inimigo atual
        
        ; --- FILTRO: Ignora se State >= STATE_DYING ---
        lda MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bcs @EnemyDeadOrDying

        lda MeleeCrabStruct::HurtTimer, y
        beq @StartAABB                  

@EnemyDeadOrDying:
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma
        rts

@StartAABB:
        ldy z:DP_WEAPON_POOL_PTR        ; Y = Arma ativa
        ldx z:DP_ENEMY_STRUCT_PTR       ; X = Inimigo ativo

        rep #$20                
        .a16
        
        lda a:WeaponStruct::Hitbox_X2, y
        ;and #$00FF              
        sta $00                 
        lda a:MeleeCrabStruct::Hurtbox_X1, x
        ;and #$00FF
        cmp $00
        bcc :+
        jmp MeleeNoCollision    

:       lda a:WeaponStruct::Hitbox_X1, y
        ;and #$00FF
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_X2, x
        ;and #$00FF
        cmp $00
        bcs :+          
        jmp MeleeNoCollision        

:       lda a:WeaponStruct::Hitbox_Y2, y
        and #$00FF
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_Y1, x
        and #$00FF
        cmp $00
        bcc :+
        jmp MeleeNoCollision        

:       lda a:WeaponStruct::Hitbox_Y1, y
        and #$00FF
        sta $00
        lda a:MeleeCrabStruct::Hurtbox_Y2, x
        and #$00FF
        cmp $00
        bcs @MeleeConfirmouImpacto   
        jmp MeleeNoCollision        

@MeleeConfirmouImpacto:
        sep #$20
        .a8

        ; Desativa hitbox da arma imediatamente
        ldy z:DP_WEAPON_POOL_PTR
        lda #$00
        sta a:WeaponStruct::Hitbox_Active, y

        lda #10
        sta z:DP_TEMP_00                ; HurtTimer = 10
        lda #1
        sta z:DP_TEMP_01                ; Dano = 2
        lda #16
        sta z:DP_TEMP_02                ; Knockback Melee = 16

        ; Converte Facing (0 = Direita, 1 = Esquerda) para sinal (0 ou $80)
        stz z:DP_TEMP_03                ; Assume 0 (Direita)
        lda BigHero + BigHeroStruct::Facing
        beq @DisparaHit
        lda #$80                        ; Se Facing != 0, liga bit 7 (Esquerda)
        sta z:DP_TEMP_03

@DisparaHit:
        jsr ApplyEnemyHit

        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y para o loop .repeat
        rts

MeleeNoCollision:
        sep #$20                
        .a8
MeleeExit:
        ldy z:DP_WEAPON_POOL_PTR        ; Restaura Y da arma para o macro do loop funcionar
        rts
.endproc

;-------------------------------------------------------------------------------

;-------------------------------------------------------------------------------
;   ApplyDamageToHero (Versão Arcade Premium - Protecão Atômica de Hitstun)
;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   ApplyDamageToHero (Versão Arcade Premium Parametrizada via Pilha)
;-------------------------------------------------------------------------------
.proc ApplyDamageToHero
    ; 1. Recupera o endereço de 16-bit da Struct do inimigo enviado via pilha
    rep #$20
    .a16
    lda 3,s
    tay                             ; Y aponta para o inimigo atual
    sep #$20
    .a8

    jsr CanHeroTakeDamage
    bcs @Abort                      ; Carry Set = imunidade ou hitbox desligada

    jsr CheckCrabHeroAABB
    bcs @Abort                      ; Carry Set = sem sobreposição (AABB)

    jsr ExecuteHeroHit              ; Colisão confirmada: aplica dano ou morte

@Abort:
    rts
.endproc

; Entrada: Y = ponteiro para MeleeCrabStruct
; Saída:   Carry Clear = elegível para dano | Carry Set = abortar
.proc CanHeroTakeDamage
    ; 1. Herói morrendo ou morto?
    lda BigHero + BigHeroStruct::State
    cmp #STATE_DYING
    beq @Invalid
    cmp #STATE_DEAD
    beq @Invalid

    ; 2. Herói em invulnerabilidade (HurtTimer > 0)?
    lda BigHero + BigHeroStruct::HurtTimer
    bne @Invalid

    ; 3. Hitbox do inimigo ativa?
    lda MeleeCrabStruct::Hitbox_Active, y
    beq @Invalid

    ; 4. Hurtbox do herói ativa?
    lda BigHero + BigHeroStruct::Hurtbox_Active
    beq @Invalid

    clc                             ; Tudo válido
    rts

@Invalid:
    sec                             ; Abortar verificação
    rts
.endproc

; Entrada: Y = ponteiro para MeleeCrabStruct
; Saída:   Carry Clear = colidiu | Carry Set = não colidiu (A retorna em 8-bit)
.proc CheckCrabHeroAABB
    rep #$20
    .a16

    ; --- TESTE DO EIXO X (16-bit completo por causa do scroll!) ---
    lda MeleeCrabStruct::Hitbox_X2, y
    sta $00
    lda BigHero + BigHeroStruct::Hurtbox_X1
    cmp $00
    bcs @Miss

    lda MeleeCrabStruct::Hitbox_X1, y
    sta $00
    lda BigHero + BigHeroStruct::Hurtbox_X2
    cmp $00
    bcc @Miss
    beq @Miss

    ; --- TESTE DO EIXO Y (8-bit com máscara) ---
    lda MeleeCrabStruct::Hitbox_Y2, y
    and #$00FF
    sta $00
    lda BigHero + BigHeroStruct::Hurtbox_Y1
    and #$00FF
    cmp $00
    bcs @Miss

    lda MeleeCrabStruct::Hitbox_Y1, y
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
    clc                             ; Colisão confirmada
    rts

@Miss:
    sep #$20
    .a8
    sec                             ; Sem colisão
    rts
.endproc


; Entrada: Y = ponteiro para MeleeCrabStruct | Acumulador em 8-bit (.a8)
.proc ExecuteHeroHit
    ; Desativa flags de colisão do frame
    stz BigHero + BigHeroStruct::Hurtbox_Active
    lda #0
    sta MeleeCrabStruct::Hitbox_Active, y

    ; --- DESCONTA HP (SUBTRAÇÃO SATURADA) ---
    lda BigHero + BigHeroStruct::HP
    sec
    sbc #1                          ; Dano padrão = 1
    bcs @SaveHP
    lda #0                          ; Evita underflow (< 0)


@SaveHP:
    STA BigHero + BigHeroStruct::HP
       ; Avisa o NMI para redesenhar a barra de vida do herói (seja HP > 0 ou HP == 0)
    lda #1
    sta HUD_Dirty_Flag

    lda BigHero + BigHeroStruct::HP ; Recarrega HP para checar flag Z (zero)
    beq @StartHeroDeath             ; Se HP == 0, inicia sequência de morte

    ; --- SOBREVIVEU: APLICA HITSTUN E KNOCKBACK ---
    lda #30
    sta BigHero + BigHeroStruct::HurtTimer
 
    LDA #3                          ; <--- Da uma tremida no cenario
    sta Mosaic_Level 

    phy
    jsr TriggerHeroDamageEffect
    ply
    rts

@StartHeroDeath:
    lda #STATE_DYING
    sta BigHero + BigHeroStruct::State
    stz BigHero + BigHeroStruct::HurtTimer
    stz BigHero + BigHeroStruct::Dying_Timer
    stz BigHero + BigHeroStruct::Dying_Anim_Frame
    lda #15
    sta BigHero + BigHeroStruct::Dying_Anim_Timer
    rts
.endproc


;-------------------------------------------------------------------------------
;   TriggerHeroDamageEffect
;   Aplica Knockback no BigHero baseado no Facing do Inimigo e trata as bordas
;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   TriggerHeroDamageEffect
;   Aplica Knockback 16-bit no BigHero baseado no Facing do Inimigo
;   e respeita os limites visíveis da Câmera (Camera_X)
;-------------------------------------------------------------------------------
.proc TriggerHeroDamageEffect
        HURT_TIME       = 30 
        KNOCKBACK_FORCE = 8

        lda #HURT_TIME
        sta BigHero + BigHeroStruct::HurtTimer

        ; Verifica a direção do caranguejo atual já carregado em Y
        lda MeleeCrabStruct::Facing, y
        bne @PushToRight
        

@PushToLeft:
        rep #$20
        .a16

        ; Calcula limite esquerdo da câmera: Camera_X + SCREEN_LEFT
        lda Camera_X
        clc
        adc #SCREEN_LEFT
        sta z:DP_TEMP_00                ; Guarda borda esquerda visível (16-bit)

        ; Subtrai o knockback da posição global do herói
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #KNOCKBACK_FORCE
        bcc @ClampLeft                  ; Se deu underflow (< 0), trava na borda

        cmp z:DP_TEMP_00                ; Compara nova posição com borda esquerda da câmera
        bcs @SaveAndFinish              ; Se X_Pos >= borda esquerda, posição válida

@ClampLeft:
        lda z:DP_TEMP_00                ; Trava na borda esquerda visível da câmera

@SaveAndFinish:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts

@PushToRight:
        rep #$20
        .a16

        ; Calcula limite direito da câmera: Camera_X + (SCREEN_RIGHT - 32)
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 32)
        sta z:DP_TEMP_00                ; Guarda borda direita visível (16-bit)

        ; Soma o knockback à posição global do herói
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #KNOCKBACK_FORCE

        cmp z:DP_TEMP_00                ; Compara nova posição com borda direita da câmera
        bcc @SaveRight                  ; Se X_Pos < borda direita, posição válida

        lda z:DP_TEMP_00                ; Trava na borda direita visível da câmera

@SaveRight:
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        rts
.endproc



;-------------------------------------------------------------------------------
;   ROTINA CENTRALIZADA DE COLISÃO COM AS BORDAS (Aritmética de Underflow)
;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   ROTINA CENTRALIZADA DE COLISÃO COM AS BORDAS (Blindagem Absoluta Anti-Underflow)
;-------------------------------------------------------------------------------
.proc ApplyEdgeCollisions
        ; === BLINDAGEM DO EIXO X (ESQUERDA / DIREITA) ===
CheckHeroLeft:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        cmp #$F000                      ; Se houve underflow negativo ($FFFx)
        bcc CheckHeroRight
        lda #0
        sta BigHero + BigHeroStruct::X_Pos
        bra CheckHeroRightDone

CheckHeroRight:
        lda BigHero + BigHeroStruct::X_Pos
        cmp #(WORLD_RIGHT - 32)         ; 2048 - 32 = 2016
        bcc CheckHeroRightDone
        lda #(WORLD_RIGHT - 32)
        sta BigHero + BigHeroStruct::X_Pos

CheckHeroRightDone:
        sep #$20
        .a8


        ; === BLINDAGEM DO EIXO Y (TETO / BASE) ===
        ; === BLINDAGEM DO EIXO Y (TETO / BASE DA RUA) ===
CheckHeroTop:
        ; Limite superior da rua: Y_Pos = 96 (Pés ficam em 96 + 64 = 160, exato no meio-fio!)
        ; Como 96 é menor que 240, essa única checagem já protege tanto contra subir nos prédios
        ; quanto contra underflow ($FF) no topo da tela!
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #96
        bcs CheckHeroBottom         ; Se Y >= 96, está dentro da rua. Checa a base.
        
        lda #96                     ; Se Y < 96, trava os pés no meio-fio
        sta BigHero + BigHeroStruct::Y_Pos
        bra CollisionDone          

CheckHeroBottom:
        ; Limite físico da base: SCREEN_BOTTOM (223) - altura do sprite (64px) = 159
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #159
        bcc CollisionDone           ; Se Y < 159, está seguro dentro da rua.
        
        lda #159                    ; Se Y >= 159, satura na borda inferior da tela
        sta BigHero + BigHeroStruct::Y_Pos

CollisionDone:
        rts
.endproc


.proc ApplyEnemyHit
        ldy z:DP_ENEMY_STRUCT_PTR       ; Y = Inimigo atingido
        sty HUD_Last_Enemy_Ptr          ; Guarda último inimigo atingido para o HUD
        lda #1
        sta HUD_Dirty_Flag              ; Avisa o NMI para atualizar a barra de HP


        ; --- INTERRUPÇÃO DE ATAQUE (HITSTUN CANCELA PREPARO/GOLPE) ---
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y
        STA a:MeleeCrabStruct::Attacking_Anim_Timer, y
        LDA #STATE_WALKING
        sta a:MeleeCrabStruct::State, y

        ; 1. Aplica Dano com Subtração Saturada (Anti-Underflow)
        lda a:MeleeCrabStruct::HP, y
        sec
        sbc z:DP_TEMP_01
        bcs @SalvaHP
        lda #0
@SalvaHP:
        ;sta a:MeleeCrabStruct::HP, y
        beq @GolpeDerradeiro            ; Se HP zerou, força arremesso de 120px + Morte!

        ; 2. Inimigo sobreviveu: incrementa contador de combo
        lda a:MeleeCrabStruct::Hit_Combo_Count, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Hit_Combo_Count, y
        cmp #4
        bcs @AtivaMegaKnockback         ; 4ª pancada: arremesso de 120px!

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
        sta z:DP_TEMP_00                ; Limite direito da câmera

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
        lda #STATE_DYING                ; Já marca como morrendo (invulnerável a novos hits)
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
        sta a:MeleeCrabStruct::HurtTimer, y     ; 20 frames de voo

        lda z:DP_TEMP_03                        ; Direção do golpe
        bmi @SetMegaKnockLeft
        lda #6                                  ; +6 px/frame * 20 = 120px
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        rts

@SetMegaKnockLeft:
        lda #<(-6)                              ; -6 px/frame * 20 = -120px
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        rts
.endproc


.proc DrawHUDPortraits
        sep #$20
        .a8

        ; --- 1. CABEÇA DO HEROI NO CANTO SUPERIOR ESQUERDO (X = 8 e 24, Y = 16) ---
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DYING
        beq @CheckEnemyPortrait

        ; Se estiver em HurtTimer, mostra a cara amassada ($80/$82), senão normal ($00/$02)
        lda BigHero + BigHeroStruct::HurtTimer
        bne @HeroHurtFace
        lda #$00
        sta z:DP_TEMP_00
        lda #$02
        sta z:DP_TEMP_01
        bra @DrawHeroHeadTiles

@HeroHurtFace:
        lda #$80
        sta z:DP_TEMP_00
        lda #$82
        sta z:DP_TEMP_01

@DrawHeroHeadTiles:
        ; Metade esquerda da cabeça (X = 8, Y = 16)
        lda #8
        sta OAMMIRROR, x
        inx
        lda #16
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda #$30                        ; Paleta 0, Prioridade 3
        sta OAMMIRROR, x
        inx

        ; Metade direita da cabeça (X = 24, Y = 16)
        lda #24
        sta OAMMIRROR, x
        inx
        lda #16
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_01
        sta OAMMIRROR, x
        inx
        lda #$30
        sta OAMMIRROR, x
        inx

        ; --- 2. CABEÇA DO ÚLTIMO INIMIGO ATINGIDO NO CANTO SUPERIOR DIREITO ---
@CheckEnemyPortrait:
        rep #$20
        .a16
        lda HUD_Last_Enemy_Ptr
        cmp #$FFFF
        beq @Done16
        tay
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        beq @Done

        ; Seleciona os 2 tiles da cabeça conforme Enemy_Type
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_DENGUE
        beq @HeadDengue
        cmp #ENEMY_TYPE_RAPA
        beq @HeadRapa

@HeadVader:
        lda #$02
        sta z:DP_TEMP_00
        lda #$04
        sta z:DP_TEMP_01
        bra @DrawEnemyHeadTiles

@HeadDengue:
        lda #$06
        sta z:DP_TEMP_00
        lda #$08
        sta z:DP_TEMP_01
        bra @DrawEnemyHeadTiles

@HeadRapa:
        lda #$E2
        sta z:DP_TEMP_00
        lda #$E4
        sta z:DP_TEMP_01

@DrawEnemyHeadTiles:
        ; Metade esquerda da cabeça do inimigo (X = 216, Y = 16)
        lda #216
        sta OAMMIRROR, x
        inx
        lda #16
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda #$31                        ; Página 1 (Vader) / Paleta 0, Prioridade 3
        sta OAMMIRROR, x
        inx

        ; Metade direita da cabeça do inimigo (X = 232, Y = 16)
        lda #232
        sta OAMMIRROR, x
        inx
        lda #16
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_01
        sta OAMMIRROR, x
        inx
        lda #$31
        sta OAMMIRROR, x
        inx
        rts

@Done16:
        sep #$20
        .a8
@Done:
        rts
.endproc

; =============================================================================
; InitMenuScreen: Liga a tela e exibe um fundo simples para seleção de fase
; =============================================================================
.proc InitMenuScreen
        sep #$20
        .a8
        stz Mosaic_Level
        stz Mosaic_Timer
        stz MOSAIC                      ; Desliga o mosaico ($2106 = $00)

        rep #$10
        .i16




        lda #$80                        ; Forced Blank (desliga a tela para mexer na VRAM/CGRAM)
        sta INIDISP

        ; --- LIMPA O TILEMAP DO BG3 ($5000 a $53FF) ---
        lda #$80
        sta VMAINC
        ldx #$5000
        stx VMADDL

        ldx #0
@ClearBG3MenuLoop:
        stz VMDATAL
        stz VMDATAH
        inx
        cpx #1024                       ; 32x32 tiles = 1024 entries
        bcc @ClearBG3MenuLoop

        ; Reseta flags de Game Over, Slow-Mo e HUD
        stz GameOver_Shown
        stz SlowMo_Counter
        stz HUD_Dirty_Flag
        stz Current_Stage

        rep #$20
        .a16
        lda #$FFFF
        sta HUD_Last_Enemy_Ptr
        sep #$20
        .a8

        ; --- CONFIGURA BG3 + OBJ PARA A TELA DE MENU ---
        lda #$09                        ; Mode 1 + BG3 Priority
        sta BGMODE
        lda #$50                        ; Tilemap BG3 em $5000
        sta BG3SC
        lda #$06                        ; Tiles BG3 em $6000
        sta BG34NBA
        stz BG3HOFS
        stz BG3HOFS
        stz BG3VOFS
        stz BG3VOFS

        ; --- PALETA DO MENU (Cor 0 = Azul escuro de fundo, Cor 1 = Amarelo/Ouro do texto) ---
        stz CGADD
        lda #$00                        ; Fundo azul escuro ($3000)
        sta CGDATA
        lda #$30
        sta CGDATA

        lda #$FF                        ; Cor 1 do BG3: Amarelo claro ($03FF)
        sta CGDATA
        lda #$03
        sta CGDATA

        ; --- ESCREVE "FASE 1" NA LINHA 12, COLUNA 13 ($518D) ---
        ldx #$518D
        stx VMADDL

        lda #$10                        ; 'F'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$08                        ; 'A'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$11                        ; 'S'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        stz VMDATAL                     ; ' ' (espaço transparente)
        stz VMDATAH
        lda #$12                        ; '1'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; --- ESCREVE "FASE 2" NA LINHA 15, COLUNA 13 ($51ED) ---
        ldx #$51ED
        stx VMADDL

        lda #$10                        ; 'F'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$08                        ; 'A'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$11                        ; 'S'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        stz VMDATAL                     ; ' ' (espaço transparente)
        stz VMDATAH
        lda #$13                        ; '2'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; --- ATIVA APENAS OBJ ($10) + BG3 ($04) = $14 NO MENU ---
        lda #$14
        sta TM

        lda #$0F                        ; Liga a tela com brilho máximo
        sta INIDISP
        rts
.endproc

.proc UpdateMenu
        sep #$20
        .a8
        rep #$10
        .i16

        ; --- 1. LEITURA DE CONTROLE PARA ALTERNAR ENTRE FASE 1 (0) E FASE 2 (1) ---
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #(UP_BUTTON | DOWN_BUTTON)
        beq @CheckStartMenu
        sep #$20
        .a8
        lda Current_Stage
        eor #$01                        ; Alterna entre 0 (Fase 1) e 1 (Fase 2)
        sta Current_Stage
        bra @DrawMenuCursor

@CheckStartMenu:
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @DrawMenuCursor

        ; --- APERTOU START: DESLIGA TELA E NMI ANTES DE REINICIALIZAR A FASE ---
        lda #$80                        ; Forced Blank (desliga a tela)
        sta INIDISP
        stz NMITIMEN                    ; DESLIGA O NMI para não interromper o InitDemo!

        lda #GAME_STATE_PLAYING
        sta Game_State
        jsr InitDemo                    ; InitDemo já liga INIDISP=$0F e NMITIMEN=$81 no final!

        lda #1
        sta HUD_Dirty_Flag              ; Pede ao próximo NMI para desenhar "BOY" e a barra!
        rts


        ; --- 2. DESENHA APENAS O CURSOR (CABEÇA DO BIGHERO) NA OAM ---
@DrawMenuCursor:
        sep #$20
        .a8
        ldx #0                          ; Ponteiro OAM = 0

        ; Calcula Y do cursor conforme a opção selecionada:
        ; FASE 1 (Linha 12 * 8 = 96 -> Y = 92) | FASE 2 (Linha 15 * 8 = 120 -> Y = 116)
        lda Current_Stage
        beq @CursorFase1
        lda #116
        bra @SetCursorY
@CursorFase1:
        lda #92
@SetCursorY:
        sta z:DP_TEMP_00                ; Salva Y do cursor

        ; Metade esquerda da cabeça do BigHero (Tile $00, X = 68)
        lda #68
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda #$00                        ; Tile esquerdo da cabeça
        sta OAMMIRROR, x
        inx
        lda #$30                        ; Paleta 0, Prioridade 3
        sta OAMMIRROR, x
        inx

        ; Metade direita da cabeça do BigHero (Tile $02, X = 84)
        lda #84
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda #$02                        ; Tile direito da cabeça
        sta OAMMIRROR, x
        inx
        lda #$30                        ; Paleta 0, Prioridade 3
        sta OAMMIRROR, x
        inx

        ; Esconde o restante dos 128 sprites da OAM
@HideMenuUnusedOAM:
        cpx #512
        bcs @DoneMenu
        inx
        lda #$E0
        sta OAMMIRROR, x
        inx
        inx
        inx
        bra @HideMenuUnusedOAM

@DoneMenu:
        rts
.endproc

; =============================================================================
; AssignEnemyRoles (Estilo TMNT: Turtles in Time - Estável e Relativo à Câmera)
; =============================================================================
.proc AssignEnemyRoles
        php
        sep #$20
        rep #$10
        .a8
        .i16

        stz AI_Role_Counter

        ldx #.loword(VaderCrab)
        jsr @ProcessEnemy

        ldx #.loword(DengueCrab)
        jsr @ProcessEnemy

        ldx #.loword(RapaNuiCrab)
        jsr @ProcessEnemy

        ldx #.loword(PennyCrab)
        jsr @ProcessEnemy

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

        ; Se o herói está dando a estrela (STATE_DODGING), congela o alvo ---
        ; Isso permite que o jogador evada os inimigos sem ser arrastado pixel a pixel!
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
        ; Calcula distância horizontal absoluta entre centros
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
        ; Se estiver muito longe (> 150px), adota o lado em que já está
        cmp #150
        sep #$20
        .a8
        bcc @KeepOrValidateRole0Side

        lda AI_Current_Side
        sta AI_Role0_Side

@KeepOrValidateRole0Side:
        ; Valida se o lado salvo ainda cabe dentro da tela visível
        lda AI_Role0_Side
        bne @CheckRole0RightSpace

@CheckRole0LeftSpace:
        ; Precisa de pelo menos 68px à esquerda do herói na tela para atacar sem sair da câmera
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #68
        sep #$20
        .a8
        bcs @SetAttackLeft              ; Tem espaço na esquerda -> mantém esquerda!
        lda #1
        sta AI_Role0_Side               ; Sem espaço na borda esquerda -> troca para direita
        bra @SetAttackRight

@CheckRole0RightSpace:
        ; Precisa de pelo menos 52px à direita do herói na tela (Hero_Rel_X <= 188)
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        cmp #188
        sep #$20
        .a8
        bcc @SetAttackRight             ; Tem espaço na direita -> mantém direita!
        stz AI_Role0_Side               ; Sem espaço na borda direita -> troca para esquerda
        bra @SetAttackLeft

; --- PAPEL 1: Atacante Secundário (sempre lado oposto ao Papel 0) ---
@DoRole1:
        lda AI_Role0_Side
        beq @SetAttackRight             ; Se Papel 0 está na Esq -> Papel 1 vai para Dir
        bra @SetAttackLeft              ; Se Papel 0 está na Dir -> Papel 1 vai para Esq

@SetAttackRight:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        ADC #36                         ; Distância limpa à frente do herói (evita sobreposição e pulo de sprite)
        jsr @ClampCamX
        sta a:MeleeCrabStruct::Target_Attack_X, x
        bra @SetAttackY

@SetAttackLeft:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #68                         ; 20px de distância + 48px de largura do caranguejo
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
        tay                     ; Y = X desejado

        tya
        sec
        sbc Camera_X            ; Posição relativa na tela
        bcc @ForceMinCam        ; Se X desejado < Camera_X -> força mínimo
        cmp #8
        bcs @CheckMaxCam
@ForceMinCam:
        lda Camera_X
        clc
        adc #8
        ply
        rts

@CheckMaxCam:
        cmp #200                ; 256 - 48 - 8 = 200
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


; ;-------------------------------------------------------------------------------
; ;   RespawnEnemy
; ;   Entrada via Pilha (3,s): Endereço 16-bit da struct do inimigo
; ;   Comportamento:
; ;     - Verifica se o inimigo morreu (HP == 0)
; ;     - Usa a sua rotina 'rand' para sortear o lado (esquerda/direita) e altura Y
; ;     - Reseta todos os status via SetupDefaultMeleeStats
; ;-------------------------------------------------------------------------------
; .proc   RespawnEnemy
;         ; 1. Pega o endereço do inimigo seguindo o seu padrão exato (3,s)
;         rep #$20
;         .a16
;         lda 3, s                        ; Lê ponteiro da struct do inimigo
;         tay                             ; Guarda em Y
;         sep #$20
;         .a8

;         ; 2. Só faz respawn se o inimigo estiver morto (HP == 0)
;         lda a:MeleeCrabStruct::HP, y
;         bne @Fim

;         ; --- 3. SORTEIA O LADO DO EIXO X (ESQUERDA OU DIREITA) ---
;         jsr rand                        ; Retorna byte aleatório em A (.a8)
;         and #$01                        ; Isola apenas o bit 0 (0 ou 1)
;         beq @NasceEsquerda

; @NasceDireita:
;         lda #$F0                        ; X = 240 (Borda direita)
;         bra @SalvaX

; @NasceEsquerda:
;         lda #$08                        ; X = 8 (Borda esquerda)

; @SalvaX:
;         sta a:MeleeCrabStruct::X_Pos, y

;         ; --- 4. SORTEIA A ALTURA DO CHÃO (EIXO Y) ---
;         jsr rand                        ; Pega um novo byte aleatório em A
;         and #$3F                        ; Limita o valor entre 0 e 63 ($00 a $3F)
;         clc
;         adc #(SCREEN_BOTTOM - 64)       ; Soma com o teto do chão (Ex: 224 - 64 = 160)
;         sta a:MeleeCrabStruct::Y_Pos, y

;         ; --- 5. RESETA OS STATUS PADRÃO ---
;         tyx                             ; Transfere ponteiro Y -> X
;         jsr SetupDefaultMeleeStats

; @Fim:
;         rts
; .endproc


; O temporal ja passou. podemos deletar isso
.proc logEnemyXYonMemory


        LDA VaderCrab + MeleeCrabStruct::X_Pos
        STA a:$81
        LDA VaderCrab + MeleeCrabStruct::Y_Pos
        STA a:$83
        
        LDA VaderCrab + MeleeCrabStruct::Target_Attack_X
        STA a:$85
        LDA VaderCrab + MeleeCrabStruct::Target_Attack_Y
        STA a:$87
        
        LDA RapaNuiCrab + MeleeCrabStruct::X_Pos
        STA a:$91
        LDA RapaNuiCrab + MeleeCrabStruct::Y_Pos
        STA a:$93
        
        LDA RapaNuiCrab + MeleeCrabStruct::Target_Attack_X
        STA a:$95
        LDA RapaNuiCrab + MeleeCrabStruct::Target_Attack_Y
        STA a:$97
        
        LDA DengueCrab + MeleeCrabStruct::X_Pos
        STA a:$A1
        LDA DengueCrab + MeleeCrabStruct::Y_Pos
        STA a:$A3
        
        LDA DengueCrab + MeleeCrabStruct::Target_Attack_X
        STA a:$A5
        LDA DengueCrab + MeleeCrabStruct::Target_Attack_Y
        STA a:$A7
        
        
        

rts
.endproc




;-------------------------------------------------------------------------------
;   EXECUcÃO AUTOMÁTICA EM V-BLANK (Hardware real manipula OAM aqui)
;-------------------------------------------------------------------------------
.proc   NMIHandler
        php
        sep #$20
        .a8

        lda RDNMI               ; Lê e limpa o flag indicador de interrupção de NMI

        ; 1. Envia OAMMIRROR via DMA
        tsx
        pea OAMMIRROR
        jsr UpdateOAMRAM
        txs

        ; 2. Atualiza o Scroll do BG1 via HDMA (Profundidade 2.5D no chão)
        sep #$20
        .a8
        stz HDMAEN                      ; Garante HDMA desligado antes de reconfigurar
        lda #$02                        ; Modo 2: Write-twice no mesmo registrador
        sta DMAP7
        lda #<BG1HOFS                   ; $0D (byte baixo de $210D)
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B                       ; Banco $00 (WRAM)
        lda #$80                        ; Ativa Canal 7
        sta HDMAEN


        ; 3. Atualiza o Scroll do BG2 (Prédios - Velocidade 0.5x / Parallax)
        rep #$20                ; A em 16-bit para dividir Camera_X por 2
        .a16
        lda Camera_X
        lsr                     ; Divide por 2
        sep #$20                ; Volta A para 8-bit
        .a8
        sta BG2HOFS             ; Byte baixo
        xba                     ; Passa byte alto para a parte baixa de A
        sta BG2HOFS             ; Byte alto

;=== codigo para degrade no ceu e chao
        sep #$20
        .a8
        stz HDMAEN                      ; Desliga HDMA antes de configurar

        ; --- Canal 6: Degradê de Sombra/Céu ($2132 = COLDATA) ---
        lda #$00                        ; Modo 0: Escreve 1 byte no registrador
        sta DMAP6
        lda #<COLDATA                   ; $32 (byte baixo de $2132)
        sta BBAD6
        ldx #.loword(HDMA_Gradient_Table)
        stx A1T6L
        lda #^HDMA_Gradient_Table       ; Banco da ROM onde está a tabela
        sta A1T6B

        ; --- Canal 7: Paralaxe 2.5D do Chão ($210D = BG1HOFS) ---
        lda #$02                        ; Modo 2: Write-twice no mesmo registrador
        sta DMAP7
        lda #<BG1HOFS                   ; $0D (byte baixo de $210D)
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B                       ; Banco $00 (WRAM)

        ; --- Dispara Canais 6 e 7 simultaneamente ---
        lda #$C0                        ; Bit 7 (Canal 7) + Bit 6 (Canal 6)
        sta HDMAEN
;=== fim codigo para degrade no ceu e chao


        JSR UpdateBG3HUD ;atualiza os life no bg3

        plp
        rti
.endproc


.proc UpdateBG3HUD
        ; Nunca desenha HUD de gameplay ou Game Over enquanto estiver no Menu!
        lda Game_State
        cmp #GAME_STATE_PLAYING
        bne @SkipHUDUpdate

        lda HUD_Dirty_Flag
        bne @RunUpdate

@SkipHUDUpdate:
        rts


@RunUpdate:
        stz HUD_Dirty_Flag
        lda #$80
        sta VMAINC

        ; =====================================================================
        ; 1. LADO ESQUERDO: TEXTO "HERO" + BARRA DE VIDA DO HERÓI (8 blocos)
        ; =====================================================================
        ; Linha 2, Coluna 5 do Tilemap BG3 -> $5000 + (2 * 32) + 5 = $5045
        ldx #$5045
        stx VMADDL

        ; Escreve "BOY " (Tiles $09, $06, $0C, $00)
        lda #$09                        ; 'B'
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$06                        ; 'O'
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$0C                        ; 'Y'
        sta VMDATAL
        LDA #$20
sta VMDATAH

        stz VMDATAL                     ; Espaço transparente ($00)
        LDA #$20
sta VMDATAH

        

        ; Linha 3, Coluna 5 do Tilemap BG3 -> $5000 + (3 * 32) + 5 = $5065
        ldx #$5065
        stx VMADDL

        ldy #0                          ; Contador de 0 a 7 (Max_HP = 8)
@HeroBarLoop:
        tya
        cmp BigHero + BigHeroStruct::HP
        bcc @HeroFullBlock
        lda #$02                        ; Tile $02 = Bloco Vazio
        bra @WriteHeroBlock
@HeroFullBlock:
        lda #$01                        ; Tile $01 = Bloco Cheio
@WriteHeroBlock:
        sta VMDATAL
        LDA #$20
sta VMDATAH

        iny
        cpy #8
        bcc @HeroBarLoop

        ; =====================================================================
        ; 2. LADO DIREITO: NOME E BARRA DO ÚLTIMO INIMIGO ATINGIDO (4 blocos)
        ; =====================================================================
        rep #$20
        .a16
        lda HUD_Last_Enemy_Ptr
        cmp #$FFFF
        bne @HasEnemyTarget             ; Se != $FFFF, continua
        jmp @ClearEnemyHUD              ; Se == $FFFF, pula longe sem erro de range

@HasEnemyTarget:
        tay                             ; Y = Ponteiro para MeleeCrabStruct
        sep #$20
        .a8

        ; Se o inimigo já morreu completamente (STATE_DEAD), limpa o lado direito
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @EnemyStillAlive            ; Se != STATE_DEAD, continua
        jmp @ClearEnemyHUD8             ; Se == STATE_DEAD, pula longe sem erro de range

@EnemyStillAlive:


        ; Linha 2, Coluna 20 do Tilemap BG3 -> $5000 + (2 * 32) + 20 = $5054
        ldx #$5054
        stx VMADDL

        ; Escreve o nome conforme o Enemy_Type
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_DENGUE
        beq @NameDengue
        cmp #ENEMY_TYPE_RAPA
        beq @NameRapa

@NameVader:                             ; "VADER" ($0A, $08, $0B, $04, $05)
        lda #$0A
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$08
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$0B
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$04
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$05
        sta VMDATAL
        LDA #$20
sta VMDATAH

        bra @DrawEnemyBar

@NameDengue:                            ; "DENG" ($0B, $04, $06, $07 - usa letras disponíveis)
        lda #$0B
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$04
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$07
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$05
        sta VMDATAL
        LDA #$20
sta VMDATAH

        stz VMDATAL
        LDA #$20
sta VMDATAH

        bra @DrawEnemyBar

@NameRapa:                              ; "RAPA " ($05, $08, $03, $08, $00)
        lda #$05
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$08
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$07
        sta VMDATAL
        LDA #$20
sta VMDATAH

        lda #$08
        sta VMDATAL
        LDA #$20
sta VMDATAH

        stz VMDATAL
        LDA #$20
sta VMDATAH


@DrawEnemyBar:
        ; Linha 3, Coluna 20 -> $5000 + (3 * 32) + 20 = $5074
        ldx #$5074
        stx VMADDL

        lda a:MeleeCrabStruct::HP, y
        sta z:DP_TEMP_00                ; Guarda HP atual do inimigo

        ldy #0                          ; Contador de 0 a 3 (Max_HP = 4)
@EnemyBarLoop:
        tya
        cmp z:DP_TEMP_00
        bcc @EnemyFullBlock
        lda #$02                        ; Bloco Vazio
        bra @WriteEnemyBlock
@EnemyFullBlock:
        lda #$01                        ; Bloco Cheio
@WriteEnemyBlock:
        sta VMDATAL
        LDA #$20
sta VMDATAH

        iny
        cpy #6
        bcc @EnemyBarLoop
        bra @CheckGameOverText          ; <--- Vai checar se precisa escrever GAME OVER

@ClearEnemyHUD:
        sep #$20
        .a8
@ClearEnemyHUD8:
        rep #$20
        .a16
        lda #$FFFF
        sta HUD_Last_Enemy_Ptr
        sep #$20
        .a8
        ldx #$5054
        stx VMADDL
        ldy #0
@ClearLine1:
        stz VMDATAL
        LDA #$20
sta VMDATAH

        iny
        cpy #6
        bcc @ClearLine1

        ldx #$5074
        stx VMADDL
        ldy #0
@ClearLine2:
        stz VMDATAL
        LDA #$20
sta VMDATAH

        iny
        cpy #6
        bcc @ClearLine2

          ; =====================================================================
        ; 3. FAIXA PRETA + TEXTO "GAME OVER" NO CENTRO DA TELA
        ; =====================================================================
@CheckGameOverText:
        lda GameOver_Shown
        bne @DrawGameOverBanner
        jmp @EndUpdateHUD

@DrawGameOverBanner:
        ; --- LINHA SUPERIOR DA FAIXA PRETA (Linha 13, Colunas 9..22) ---
        ldx #$51A9
        stx VMADDL
        ldy #0
@TopBlackRow:
        lda #$0F                        ; Bloco preto sólido
        sta VMDATAL
        lda #$20                        ; Prioridade máxima
        sta VMDATAH
        iny
        cpy #14
        bcc @TopBlackRow

        ; --- LINHA CENTRAL COM "GAME OVER" (Linha 14, Colunas 9..22) ---
        ldx #$51C9
        stx VMADDL

        ; 2 blocos pretos à esquerda
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; "GAME"
        lda #$0D                        ; 'G'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$08                        ; 'A'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0E                        ; 'M'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; Espaço preto no meio (' ')
        lda #$0F                        ; Bloco preto no lugar do espaço transparente!
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; "OVER"
        lda #$06                        ; 'O'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0A                        ; 'V'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$05                        ; 'R'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; 3 blocos pretos à direita
        ldy #0
@RightBlackPad:
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #3
        bcc @RightBlackPad

        ; --- LINHA INFERIOR DA FAIXA PRETA (Linha 15, Colunas 9..22) ---
        ldx #$51E9
        stx VMADDL
        ldy #0
@BottomBlackRow:
        lda #$0F                        ; Bloco preto sólido
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #14
        bcc @BottomBlackRow

@EndUpdateHUD:
        rts
.endproc


.proc UpdateFloorHDMA
        php
        sep #$20
        .a8

        ; --- Topo da tela (Scanlines 0..159 = 128 + 32 linhas a 1.0x) ---
        lda #$80
        sta HDMA_Floor_Table + 0
        lda Camera_X
        sta HDMA_Floor_Table + 1
        lda Camera_X + 1
        sta HDMA_Floor_Table + 2

        lda #32
        sta HDMA_Floor_Table + 3
        lda Camera_X
        sta HDMA_Floor_Table + 4
        lda Camera_X + 1
        sta HDMA_Floor_Table + 5

        ; --- Calcula parcelas base em 16-bit ---
        rep #$20
        .a16
        lda Camera_X
        lsr                             ; A = CamX / 2
        sta TempWord0                   ; TempWord0 = 0.5x
        lsr                             ; A = CamX / 4
        sta TempWord1                   ; TempWord1 = 0.25x
        lsr                             ; A = CamX / 8
        sta TempWord2                   ; TempWord2 = 0.125x

        ; Faixa 1 (Y=160..167): 1.125x = CamX + 0.125x
        lda Camera_X
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 7

        ; Faixa 2 (Y=168..175): 1.250x = CamX + 0.25x
        lda Camera_X
        clc
        adc TempWord1
        sta HDMA_Floor_Table + 10

        ; Faixa 3 (Y=176..183): 1.375x = CamX + 0.25x + 0.125x
        lda Camera_X
        clc
        adc TempWord1
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 13

        ; Faixa 4 (Y=184..191): 1.500x = CamX + 0.5x
        lda Camera_X
        clc
        adc TempWord0
        sta HDMA_Floor_Table + 16

        ; Faixa 5 (Y=192..199): 1.625x = CamX + 0.5x + 0.125x
        lda Camera_X
        clc
        adc TempWord0
        clc
        adc TempWord2
        sta HDMA_Floor_Table + 19

        ; Faixa 6 (Y=200..207): 1.750x = CamX + 0.5x + 0.25x
        lda Camera_X
        clc
        adc TempWord0
        clc
        adc TempWord1
        sta HDMA_Floor_Table + 22

        ; Faixa 7 (Y=208..215): 1.875x = (CamX * 2) - 0.125x
        lda Camera_X
        asl
        sec
        sbc TempWord2
        sta HDMA_Floor_Table + 25

        ; Faixa 8 (Y=216..223): 2.000x = CamX * 2
        lda Camera_X
        asl
        sta HDMA_Floor_Table + 28

        ; --- Preenche as alturas (8 linhas cada) e o terminador ---
        sep #$20
        .a8
        lda #8
        sta HDMA_Floor_Table + 6
        sta HDMA_Floor_Table + 9
        sta HDMA_Floor_Table + 12
        sta HDMA_Floor_Table + 15
        sta HDMA_Floor_Table + 18
        sta HDMA_Floor_Table + 21
        sta HDMA_Floor_Table + 24
        sta HDMA_Floor_Table + 27

        stz HDMA_Floor_Table + 30       ; Terminador (0 linhas)

        plp
        rts
.endproc


.proc UpdateGameOverMosaic
        sep #$20
        .a8

        lda Mosaic_Level
        cmp #10                         ; Já chegou no tamanho máximo ?
        beq @ApplyRegister              ; Se sim, apenas mantém o efeito ativo

        inc Mosaic_Timer
        lda Mosaic_Timer
        cmp #3                          ; Velocidade: sobe 1 nível a cada 3 frames (~0.75s total)
        bcc @ApplyRegister

        stz Mosaic_Timer
        inc Mosaic_Level

@ApplyRegister:
        lda Mosaic_Level
        asl
        asl
        asl
        asl                             ; Desloca nível (0..15) para os bits altos (SSSS0000)
        ora #$03                        ; Aplica apenas em BG1 + BG2 (mantém BG3/GAME OVER nítido!)
        sta MOSAIC                      ; $2106
        rts
.endproc

.proc UpdateHitMosaic
        sep #$20
        .a8
        lda Mosaic_Level
        beq @Done                       ; Se já é 0, não faz nada

        dec Mosaic_Level                ; Cai 1 nível por frame (5 -> 4 -> 3 -> 2 -> 1 -> 0)
        lda Mosaic_Level
        asl
        asl
        asl
        asl                             ; Move para os bits altos (SSSS0000)
        ora #$03                        ; Afeta apenas BG1 e BG2 (mantém HUD/BG3 nítido)
        sta MOSAIC                      ; $2106
@Done:
        rts
.endproc


;-------------------------------------------------------------------------------
;   VETOR DE PROSPECcÃO DE HARDWARE
;-------------------------------------------------------------------------------
.proc   IRQHandler
        rti
.endproc



.proc drawDP_ENEMY_DRAW_XYDebug
        LDA DP_ENEMY_DRAW_X
        sta OAMMIRROR, x
        inx
        
        lda DP_ENEMY_DRAW_Y
        sta OAMMIRROR, x
        inx
        
        lda #$8A
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        INX
        RTS

.endproc



.proc drawVaderXYDebug
        
        lda VaderCrab + MeleeCrabStruct::X_Pos
        sta OAMMIRROR, x
        inx
        
        lda VaderCrab + MeleeCrabStruct::Y_Pos
        sta OAMMIRROR, x
        inx
        
        lda #$CE
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        INX
        RTS
        
.endproc

.proc drawDengueXYDebug
        
        lda DengueCrab + MeleeCrabStruct::X_Pos
        sta OAMMIRROR, x
        inx
        
        lda DengueCrab + MeleeCrabStruct::Y_Pos
        sta OAMMIRROR, x
        inx
        
        lda #$CE
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        INX
        RTS
.endproc

.proc drawHeroCenterDebug
        

        rep #$20
        .a16
        lda DP_HERO_CENTER_X
        sec
        sbc Camera_X
        STA OAMMIRROR, x
        sep #$20
        .a8
        inx
        
        lda DP_HERO_CENTER_Y
        sta OAMMIRROR, x
        inx
        
        lda #$88
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        inx

Finish:
        rts    
    
.endproc


.MACRO DRAW_ENEMY_HURTBOX_DEBUG enemy_addr
    .local @SkipAll, @SkipSprite1, @CheckSprite2, @DoneMacro

    ; Não desenha se o inimigo estiver morto (STATE_DEAD)
    lda enemy_addr + MeleeCrabStruct::State
    cmp #STATE_DEAD
    beq @SkipAll

    ; --- SPRITE 1 (X1, Y1) ---
    rep #$20
    .a16
    lda enemy_addr + MeleeCrabStruct::Hurtbox_X1
    sec
    sbc Camera_X                        ; Converte World_X -> Screen_X
    sta z:DP_TEMP_00
    and #$FF00                          ; Verifica se está dentro de 0..255
    bne @SkipSprite1                    ; Se estiver fora da tela, pula

    sep #$20
    .a8
    lda z:DP_TEMP_00
    sta a:OAMMIRROR, X
    inx
    lda enemy_addr + MeleeCrabStruct::Hurtbox_Y1
    sta a:OAMMIRROR, X
    inx
    lda #$88
    sta a:OAMMIRROR, X
    inx
    lda #$30
    sta a:OAMMIRROR, X
    inx
    bra @CheckSprite2

@SkipSprite1:
    sep #$20
    .a8

@CheckSprite2:
    ; --- SPRITE 2 (X2, Y2) ---
    rep #$20
    .a16
    lda enemy_addr + MeleeCrabStruct::Hurtbox_X2
    sec
    sbc Camera_X                        ; Converte World_X -> Screen_X
    sta z:DP_TEMP_00
    and #$FF00
    bne @DoneMacro

    sep #$20
    .a8
    lda z:DP_TEMP_00
    sta a:OAMMIRROR, X
    inx
    lda enemy_addr + MeleeCrabStruct::Hurtbox_Y2
    sta a:OAMMIRROR, X
    inx
    lda #$88
    sta a:OAMMIRROR, X
    inx
    lda #$30
    sta a:OAMMIRROR, X
    inx
    bra @SkipAll

@DoneMacro:
    sep #$20
    .a8
@SkipAll:
.endmacro

.proc DrawHurtboxDebug
    DRAW_ENEMY_HURTBOX_DEBUG VaderCrab
    DRAW_ENEMY_HURTBOX_DEBUG DengueCrab
    DRAW_ENEMY_HURTBOX_DEBUG RapaNuiCrab
    rts
.endproc

.MACRO DRAW_HITBOX_DEBUG weapon_addr
    .local @SkipAll, @SkipSprite1, @CheckSprite2, @DoneMacro

    ; Só desenha se a hitbox desta arma estiver ativa no frame atual!
;     lda weapon_addr + WeaponStruct::Hitbox_Active
;     beq @SkipAll

    ; --- SPRITE 1 (X1, Y1) ---
    rep #$20
    .a16
    lda weapon_addr + WeaponStruct::Hitbox_X1
    sec
    sbc Camera_X                        ; Converte World_X -> Screen_X
    sta z:DP_TEMP_00
    and #$FF00                          ; Verifica se está entre 0 e 255
    bne @SkipSprite1                    ; Se saiu da tela, pula este ponto

    sep #$20
    .a8
    lda z:DP_TEMP_00
    sta a:OAMMIRROR, X
    inx
    lda weapon_addr + WeaponStruct::Hitbox_Y1
    sta a:OAMMIRROR, X
    inx
    lda #$88
    sta a:OAMMIRROR, X
    inx
    lda #$30
    sta a:OAMMIRROR, X
    inx
    bra @CheckSprite2

@SkipSprite1:
    sep #$20
    .a8

@CheckSprite2:
    ; --- SPRITE 2 (X2, Y2) ---
    rep #$20
    .a16
    lda weapon_addr + WeaponStruct::Hitbox_X2
    sec
    sbc Camera_X                        ; Converte World_X -> Screen_X
    sta z:DP_TEMP_00
    and #$FF00
    bne @DoneMacro

    sep #$20
    .a8
    lda z:DP_TEMP_00
    sta a:OAMMIRROR, X
    inx
    lda weapon_addr + WeaponStruct::Hitbox_Y2
    sta a:OAMMIRROR, X
    inx
    lda #$88
    sta a:OAMMIRROR, X
    inx
    lda #$30
    sta a:OAMMIRROR, X
    inx
    bra @SkipAll

@DoneMacro:
    sep #$20
    .a8
@SkipAll:
.endmacro

.proc DrawWeaponHitboxDebug
    DRAW_HITBOX_DEBUG WeaponA
    DRAW_HITBOX_DEBUG WeaponB
    DRAW_HITBOX_DEBUG WeaponC
    DRAW_HITBOX_DEBUG WeaponD
    DRAW_HITBOX_DEBUG WeaponE
    rts
.endproc


.proc DrawDengueHitboxDebug
        lda DengueCrab + MeleeCrabStruct::Hitbox_X1
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_Y1
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_X2
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_Y2
        sta a:OAMMIRROR, X
        inx
        lda #$86
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta OAMMIRROR, X
        inx
        rts
.endproc


.proc DrawHitboxDebug
        LDA VaderCrab + MeleeCrabStruct::Hitbox_X1
        sta a:OAMMIRROR, X
        inx
        lda VaderCrab + MeleeCrabStruct::Hitbox_Y1
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        inx
        lda VaderCrab + MeleeCrabStruct::Hitbox_X2
        sta a:OAMMIRROR, X
        inx
        lda VaderCrab + MeleeCrabStruct::Hitbox_Y2
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta OAMMIRROR, X
        INX
        
        LDA DengueCrab + MeleeCrabStruct::Hitbox_X1
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_Y1
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_X2
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Hitbox_Y2
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta OAMMIRROR, X
        INX
        
        LDA RapaNuiCrab + MeleeCrabStruct::Hitbox_X1
        sta a:OAMMIRROR, X
        inx
        lda RapaNuiCrab + MeleeCrabStruct::Hitbox_Y1
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        inx
        lda RapaNuiCrab + MeleeCrabStruct::Hitbox_X2
        sta a:OAMMIRROR, X
        inx
        lda RapaNuiCrab + MeleeCrabStruct::Hitbox_Y2
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta OAMMIRROR, X
        inx
        rts
.endproc


.proc DrawtargetEnemyXYDebug

        rep #$20
        .a16
        lda VaderCrab + MeleeCrabStruct::Target_Attack_X
        sec
        sbc Camera_X
        sta a:OAMMIRROR, X
        sep #$20
        .a8

        inx
        lda VaderCrab + MeleeCrabStruct::Target_Attack_Y
        sta a:OAMMIRROR, X
        inx
        lda #$86
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        INX
        
        rep #$20
        .a16
        lda RapaNuiCrab + MeleeCrabStruct::Target_Attack_X
        sec
        sbc Camera_X
        sta a:OAMMIRROR, X
        sep #$20
        .a8
        inx
        lda RapaNuiCrab + MeleeCrabStruct::Target_Attack_Y
        sta a:OAMMIRROR, X
        inx
        lda #$86
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        INX
        
        rep #$20
        .a16
        lda DengueCrab + MeleeCrabStruct::Target_Attack_X
        sec
        sbc Camera_X
        sta a:OAMMIRROR, X
        sep #$20
        .a8
        inx
        lda DengueCrab + MeleeCrabStruct::Target_Attack_Y
        sta a:OAMMIRROR, X
        inx
        lda #$86
        sta a:OAMMIRROR, X
        inx
        lda #$30
        sta a:OAMMIRROR, X
        inx
        rts
.endproc


.proc DrawDengueAttackSectorDebug
        
        LDA DengueCrab + MeleeCrabStruct::X_Pos
        sta a:OAMMIRROR, X
        inx
        lda DengueCrab + MeleeCrabStruct::Y_Pos
        sta a:OAMMIRROR, X
        inx
        lda #$88
        sta a:OAMMIRROR, X
        INX
        
        LDA DengueCrab + MeleeCrabStruct::Attack_Sector
        CMP #0                          
        beq @SetorSupDireito
        cmp #1                          
        beq @SetorSupEsquerdo
        cmp #2                          
        beq @SetorInfDireito

@SetorInfEsquerdo:
        lda #$30

@SetorSupDireito:
        lda #$70

@SetorSupEsquerdo:
        lda #$B0

@SetorInfDireito:
        lda #$F0
        
@Continue:
        sta a:OAMMIRROR, X
        inx
        RTS
.endproc


.proc drawHeroHitBoxDebug
        LDA BigHero + BigHeroStruct::Hurtbox_X1
        sta OAMMIRROR, x
        inx
        
        lda BigHero + BigHeroStruct::Hurtbox_Y1
        sta OAMMIRROR, x
        inx
        
        lda #$8A
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        inx

        lda BigHero + BigHeroStruct::Hurtbox_X2
        sta OAMMIRROR, x
        inx
        
        lda BigHero + BigHeroStruct::Hurtbox_Y2
        sta OAMMIRROR, x
        inx
        
        lda #$8A
        sta OAMMIRROR, x
        inx

        lda #$30                         
        sta OAMMIRROR, x
        INX
        rts
.endproc





;-------------------------------------------------------------------------------
;   ALOCAcÃO DE VARIÁVEIS NA WRAM 
;-------------------------------------------------------------------------------
.segment "BSS"
.export BigHero 
.export PennyCrab
.export VaderCrab
.export DengueCrab
.export RapaNuiCrab
.export WeaponA
.export WeaponB
.export WeaponC
.export WeaponD
.export WeaponE
.export Bullet
.export Bullet2


BigHero:         .tag BigHeroStruct
PennyCrab:       .tag MeleeCrabStruct
VaderCrab:       .tag MeleeCrabStruct
DengueCrab:       .tag MeleeCrabStruct
RapaNuiCrab:       .tag MeleeCrabStruct


WeaponA:         .tag WeaponStruct
WeaponB:         .tag WeaponStruct
WeaponC:         .tag WeaponStruct
WeaponD:         .tag WeaponStruct
WeaponE:         .tag WeaponStruct
Bullet:          .tag BulletStruct
Bullet2:          .tag BulletStruct


FrameCounter:    .res 1    ; Contador global de frames (0 a 255)
.export FrameCounter

Camera_X: .res 2        ; Posição horizontal da câmera (16-bit: 0 a 65535)
.export Camera_X

Stage_Script_Ptr: .res 2  ;1. onde estamos no roteiro da fase
.export Stage_Script_Ptr


Game_State:      .res 1                 ; 0 = Menu, 1 = Jogando
.export Game_State

Current_Stage:   .res 1                 ; 0 = Fase 1, 1 = Fase 2
.export Current_Stage


HUD_Last_Enemy_Ptr: .res 2              ; Ponteiro ($FFFF = nenhum inimigo atingido ainda)
.export HUD_Last_Enemy_Ptr
HUD_Dirty_Flag:     .res 1              ; 1 = NMI precisa redesenhar barras de HP no BG3
.export HUD_Dirty_Flag


SlowMo_Counter:     .res 1          ; Contador de frames para câmera lenta na morte
.export SlowMo_Counter
GameOver_Shown:     .res 1          ; 1 = Texto GAME OVER já foi escrito no BG3
.export GameOver_Shown

; Tabela HDMA para BG1HOFS 
HDMA_Floor_Table: .res 34
.export HDMA_Floor_Table

;Tempeord usadas para desenhar chao da rua com parlaxe
TempWord0: .res 2
TempWord1: .res 2
TempWord2: .res 2


Mosaic_Level: .res 1                    ; Nível atual do mosaico (0 a 15)
Mosaic_Timer: .res 1                    ; Divisor de velocidade (frames entre cada passo)


.segment "RODATA"

; Tabela HDMA Suave para COLDATA ($2132) - Passos de 1 unidade (sem degraus visíveis)
HDMA_Gradient_Table:
        ; --- Céu (Y = 0..63): degradê contínuo desde o topo, bem sutil ---
        .byte 8, $E0 | 8
        .byte 8, $E0 | 7
        .byte 8, $E0 | 6
        .byte 8, $E0 | 5
        .byte 8, $E0 | 4
        .byte 8, $E0 | 3
        .byte 8, $E0 | 2
        .byte 8, $E0 | 1
        .byte 32, $E0 | 0                ; Resto do céu (Y = 64..95) limpo

        ; --- Prédios e Calçada (Y = 96..159) ---
        .byte 64, $E0 | 0

        ; --- Rua / Chão (Y = 160..223): sombra progressiva ---
        .byte 8, $E0 | 0
        .byte 8, $E0 | 1
        .byte 8, $E0 | 2
        .byte 8, $E0 | 3
        .byte 8, $E0 | 4
        .byte 8, $E0 | 5
        .byte 8, $E0 | 6
        .byte 8, $E0 | 7
        .byte 0                         ; Terminador HDMA
