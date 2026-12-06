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
.INCLUDE "Stage.inc"
.INCLUDE "Collision.inc"
.INCLUDE "HUD.inc"
.INCLUDE "Effects.inc"
.include "EnemyAI.inc"

;-------------------------------------------------------------------------------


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


; -----------------------------------------------------------------------------
;   DrawUnequippedWeapon
;   Entrada: Y = Ponteiro 16-bit para WeaponStruct
;   Desenha a arma apenas se NÃO estiver equipada (chão ou arremessada)
; -----------------------------------------------------------------------------
.proc DrawUnequippedWeapon
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        beq @SkipEquipped
        jsr DrawDroppedWeapon
@SkipEquipped:
        rts
.endproc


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
        jsr UpdateAllEnemies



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

        jsr UpdateAllBullets

        ; 3. FILTRO DE COLISÕES & REGRAS DE GAMEPLAY
        JSR UpdateAllCollisions
        



        
        ; 4. SISTEMA DE RENDERIZAÇÃO FINAL
         ldx #$0000     

        jsr DrawAllBullets

        ; Ordena e desenha Herói (+ arma equipada) + Inimigos por profundidade Y (Y-Sorting 2.5D)
        jsr DrawAllActorsSorted

        ; Desenha apenas as armas no chão ou arremessadas (pula a arma equipada pelo herói)
        ldy #.loword(WeaponA)
        jsr DrawUnequippedWeapon
        
        ldy #.loword(WeaponB)
        jsr DrawUnequippedWeapon

        ldy #.loword(WeaponC)
        jsr DrawUnequippedWeapon

        ldy #.loword(WeaponD)
        jsr DrawUnequippedWeapon

        ldy #.loword(WeaponE)
        jsr DrawUnequippedWeapon

        jsr DrawHUDPortraits            ; Mostra os retratos lá em cima na OAM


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
       jsr ApplyEffectsHDMA
;=== fim codigo para degrade no ceu e chao


        JSR UpdateBG3HUD ;atualiza os life no bg3

        plp
        rti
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




Mosaic_Timer: .res 1                    ; Divisor de velocidade (frames entre cada passo)
.export Mosaic_Timer
Mosaic_Level: .res 1                    ; Nível atual do mosaico (0 a 15)
.export Mosaic_Level


