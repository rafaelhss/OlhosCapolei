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
.INCLUDE "EnemyAI.inc"
.INCLUDE "Audio.inc"
.INCLUDE "StomperCrab.inc"
.INCLUDE "SpecialItems.inc"
.INCLUDE "MiniCrabSwarm.inc"
.include "MediumCrab.inc"


.import UpdateAllEnemyBullets
.import DrawAllEnemyBullets
.import UpdateGoSignAnim
.import UpdateRaveColorMath
.import ExecuteSuperScreenDamage
.import UpdateTechnoText
.import UpdateRaveBritneyVRAM
.import DrawRaveBritney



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
        TXS
        

        ; Zera toda a WRAM baixa ($0000-$1EFF) para eliminar lixo de Flashcart!
        ldx #$0000
@ClearLowWRAM:
        stz $0000, x
        inx
        cpx #$1f00
        bne @ClearLowWRAM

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
        cmp #WEAPON_STATE_INACTIVE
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
        
        JSR UpdateAudio                 ; ◄ Despacha fila SNESMOD para o SPC700 (1x/frame)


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
        ; 2.5 CONTROLE DA CENA DO SUPER (INTRO -> RAVE -> IMPACTO)
        ; ---------------------------------------------------------
        ; Fase A: Intro com Britney 64x64 + "LET'S HAVE A TECHNO PARTY!"
        lda Super_Intro_Timer
        beq @CheckRavePhase

        dec Super_Intro_Timer
        beq @StartRavePhase             ; Terminou a intro -> inicia os 5s de Rave!

        jsr ForceAllEnemiesResting      ; Mantém inimigos em resting durante o aviso
        bra @DoneSuperRaveCheck

@StartRavePhase:
        stz Go_Quote_Mode               ; Reseta modo da frase para o GO! normal
        lda #1
        sta Rave_Mode_Active
        stz Rave_Timer
        stz Rave_Color_Idx

        rep #$20
        .a16
        lda #180                        ; 300 frames = 5 segundos de Rave
        sta Super_Rave_Timer
        sep #$20
        .a8
        jsr ForceAllEnemiesResting
        bra @DoneSuperRaveCheck

        ; Fase B: Rave (5 segundos)
@CheckRavePhase:
        rep #$20
        .a16
        lda Super_Rave_Timer
        beq @DoneSuperRaveCheck

        dec a
        sta Super_Rave_Timer
        beq @TriggerSuperImpact         ; Chegou a 0 -> dispara terremoto e dano!

        sep #$20
        .a8
        jsr ForceAllEnemiesResting
        bra @DoneSuperRaveCheck

@TriggerSuperImpact:
        sep #$20
        .a8
        stz Rave_Mode_Active            ; Desliga luzes de boate
        jsr ExecuteSuperScreenDamage    ; Treme a tela e aplica os 10 de dano!

@DoneSuperRaveCheck:
        sep #$20
        .a8
        ; ---------------------------------------------------------
        ; 3. IA E MOVIMENTAÇÃO DOS INIMIGOS (ESTILO TMNT)
        ; ---------------------------------------------------------
        jsr UpdateAllEnemies



        LDX #0
@UpdateWeaponsLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @DoneUpdateWeapons
        phx
        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8
        jsr UpdateProjectiles
        plx
        inx
        inx
        bra @UpdateWeaponsLoop
@DoneUpdateWeapons:

        JSR UpdateAllBullets
        JSR UpdateAllEnemyBullets
        jsr UpdateAllSpecialItems

        ; 3. FILTRO DE COLISÕES & REGRAS DE GAMEPLAY
        JSR UpdateAllCollisions
        
        jsr UpdateMiniCrabSwarm

        jsr UpdateAllMediumCrabs        


        
        ; 4. SISTEMA DE RENDERIZAÇÃO FINAL
         ldx #$0000     

        jsr DrawAllBullets

        JSR DrawAllEnemyBullets
        
        
        
        ; Ordena e desenha Herói (+ arma equipada) + Inimigos por profundidade Y (Y-Sorting 2.5D)
        JSR DrawAllActorsSorted
        
        jsr DrawRaveBritney

        jsr DrawMiniCrabSwarm
        
        jsr DrawAllSpecialItems


        LDA Rave_Mode_Active
        bne @DoneDrawGroundWeapons

        ; Desenha apenas as armas no chão ou arremessadas (pula a arma equipada pelo herói)
        LDY #0
@DrawGroundWeaponsLoop:
        cpy #(WEAPON_POOL_COUNT * 2)
        bcs @DoneDrawGroundWeapons
        phy
        rep #$20
        .a16
        lda a:Weapon_Pool, y
        tay
        sep #$20
        .a8
        jsr DrawUnequippedWeapon
        ply
        iny
        iny
        bra @DrawGroundWeaponsLoop
@DoneDrawGroundWeapons:


        JSR DrawHUDPortraits            ; Mostra os retratos lá em cima na OAM
        jsr DrawHUDCollectibles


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
;   ForceAllEnemiesResting
;   Mantém todos os inimigos vivos em STATE_RESTING durante os 5s de Rave
;-------------------------------------------------------------------------------
.proc ForceAllEnemiesResting
        sep #$20
        .a8

        ldx #.loword(VaderCrab)
        jsr @SetResting
        ldx #.loword(DengueCrab)
        jsr @SetResting
        ldx #.loword(RapaNuiCrab)
        jsr @SetResting
        ldx #.loword(PennyCrab)
        jsr @SetResting
        rts

@SetResting:
        lda a:MeleeCrabStruct::State, x
        cmp #STATE_DYING
        bcs @SkipEnemy                  ; Ignora mortos, morrendo ou ainda não spawnados

        lda #STATE_RESTING
        sta a:MeleeCrabStruct::State, x
        lda #10                         ; Mantém Resting_Timer > 0 para não sair do estado
        sta a:MeleeCrabStruct::Resting_Timer, x
        stz a:MeleeCrabStruct::Hitbox_Active, x
@SkipEnemy:
        rts
.endproc


;-------------------------------------------------------------------------------
;   EXECUcÃO AUTOMÁTICA EM V-BLANK (Hardware real manipula OAM aqui)
;-------------------------------------------------------------------------------
.proc   NMIHandler
        php                     ; Salva P (status original do GameLoop)
        rep #$30                ; Força A, X e Y para 16-bit para salvar os 16 bits completos!
        .a16
        .i16
        pha                     ; Salva A (16-bit completo)
        phx                     ; Salva X (16-bit completo)
        phy                     ; Salva Y (16-bit completo)

        sep #$20                ; Agora sim pode usar A em 8-bit e X/Y em 16-bit com segurança!
        .a8
        .i16

        lda RDNMI               ; Lê e limpa o flag indicador de interrupção de NMI

        ; 1. Envia OAMMIRROR via DMA
        tsx
        pea OAMMIRROR
        jsr UpdateOAMRAM
        txs

        ; 3. Atualiza o Scroll do BG2 (Prédios - Velocidade 0.5x / Parallax)
        rep #$20
        .a16
        lda Camera_X
        lsr
        sep #$20
        .a8
        sta BG2HOFS
        xba
        sta BG2HOFS

        ; 4. Efeito de Terremoto (Screen Shake no impacto do Stomper)
        lda Screen_Shake_Timer
        beq @NoScreenShake
        dec Screen_Shake_Timer
        and #$01
        beq @ShakeUp
        lda #3
        bra @WriteVOFS
@ShakeUp:
        lda #<(-3)
        bra @WriteVOFS
@NoScreenShake:
        lda #0
@WriteVOFS:
        sta BG1VOFS
        stz BG1VOFS
        sta BG2VOFS
        stz BG2VOFS


        ; 5. Atualizações de VRAM (HUD, placa GO GO GO e texto TECHNO)
        JSR UpdateBG3HUD
        JSR UpdateGoSignAnim
        JSR UpdateTechnoText
        JSR UpdateRaveBritneyVRAM

        ; 6. Configura HDMA e Color Math para o frame que vai começar
        jsr ApplyEffectsHDMA
        jsr UpdateRaveColorMath

        ; --- RESTAURA TODOS OS REGISTRADORES DO GAMELOOP ANTES DO RTI ---
        rep #$30                ; Volta A, X e Y para 16-bit para restaurar os 16 bits completos!
        .a16
        .i16
        ply                     ; Restaura Y original do GameLoop
        plx                     ; Restaura X original do GameLoop
        pla                     ; Restaura A original do GameLoop
        plp                     ; Restaura P original (tamanhos .a/.i e flags do GameLoop)
        rti
.endproc



;-------------------------------------------------------------------------------
;   VETOR DE PROSPECcÃO DE HARDWARE
;-------------------------------------------------------------------------------
.proc   IRQHandler
        rti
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

EnemyBullet1:    .tag EnemyBulletStruct
EnemyBullet2:    .tag EnemyBulletStruct
.export EnemyBullet1
.export EnemyBullet2

SpecialItem1:    .tag SpecialItemStruct
SpecialItem2:    .tag SpecialItemStruct
.export SpecialItem1
.export SpecialItem2

Collectibles_Mask:  .res 2          ; Bitmask 16-bit dos 9 colecionáveis (Bits 0..8)
Collectibles_Count: .res 1          ; Quantidade total coletada (0..9)
.export Collectibles_Mask, Collectibles_Count

Camera_Lock_X:   .res 2          ; $FFFF = Livre | Outro valor = X máximo da câmera
.export Camera_Lock_X

Go_Sign_Timer:   .res 1          ; > 0 = Aviso "GO!" ativo na tela
.export Go_Sign_Timer

Go_Sign_Dirty:   .res 1          ; 1 = Precisa apagar o "GO!" no NMI
.export Go_Sign_Dirty


Rave_Mode_Active: .res 1        ; 0 = Desligado, 1 = Luzes de rave ativas
.export Rave_Mode_Active
Rave_Timer:       .res 1
Rave_Color_Idx:   .res 1
.export Rave_Timer, Rave_Color_Idx


Super_Flash_Timer: .res 1       ; Timer de clarão/efeito visual na tela ao ativar
.export  Super_Flash_Timer

Super_Rave_Timer: .res 2        ; 300 frames = 5 segundos de Rave antes do impacto
.export Super_Rave_Timer


Techno_Text_Drawn: .res 1       ; 1 = Palavra "TECHNO" está desenhada no BG3
.export Techno_Text_Drawn


Britney_VRAM_Loaded: .res 1     ; 0 = Vader na VRAM $1000 | 1 = Britney 64x128 na VRAM $1000
.export Britney_VRAM_Loaded


Super_Intro_Timer: .res 1       ; 150 frames (2.5s) de aviso "LET'S HAVE A TECHNO PARTY!"
.export Super_Intro_Timer
Go_Quote_Mode:     .res 1       ; 0 = "GIMME, GIMME MORE!" | 1 = "LET'S HAVE A TECHNO PARTY!"
.export Go_Quote_Mode

Reserve_Weapon_Ptr: .res 2      ; Ponteiro ($FFFF = contêiner vazio)
.export Reserve_Weapon_Ptr