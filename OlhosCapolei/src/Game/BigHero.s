; -----------------------------------------------------------------------------
;   File: BigHero.s (Konami/Capcom Architecture Style - Refactored)
;   Description: High-performance dynamic table-driven renderer for BigHero
; -----------------------------------------------------------------------------

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Registers.inc"
.include "Weapon2.inc"

.include "Audio.inc"

.import BigHero
.import FrameCounter
.import LoadActiveWeaponToY
.import ProcessWeaponAttack
.import ProcessMeleeAttack
.import ProcessFireAttack
.import rand
.import Camera_X
.import Camera_Lock_X

.import Rave_Mode_Active
.import Super_Intro_Timer
.import Go_Quote_Mode
.import Go_Sign_Timer
.import HUD_Dirty_Flag

.import Reserve_Weapon_Ptr
.import Weapon_Pool

.import Stage_Max_Camera_X

.import Stage_Attacks_Total




.export DrawBigHero, MoveBigHero

.segment "RODATA"
CAMERA_CATCHUP_SPEED = 4        ; Velocidade máxima de recuperação da câmera (px/frame)

PICKUP_DISTANCE  = 32        ; Tolerância em pixels para conseguir pegar a arma
WALK_ANIM_SPEED  = 8         ; Frequência de troca de pernas (a cada 8 frames da PPU)

DODGE_DURATION   = 16        ; 16 frames * 5 px/frame = 80 pixels
DODGE_SPEED_X    = 5         ; Velocidade horizontal da estrela (px/frame)
DODGE_COOLDOWN   = 16        ; Cooldown pós-estrela (~0.26s)



; =============================================================================
; BANCO DE MATRIZES DE ANIMAÇÃO (Layouts de 8 blocos x 4 bytes = 32 bytes)
; Formato: Offset_X, Offset_Y, Tile_ID, Atributos
; =============================================================================

; FRAME 0: Guarda Neutra (Pés Parados)
BigHero_Layout_Idle:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$40,$30, 16,32,$42,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME 1: Caminhada (Passo Aberto A)
BigHero_Layout_Walk:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$A8,$30, 16,32,$AA,$30
    .byte 0,48,$C8,$30, 16,48,$CA,$30

; FRAME 2: Caminhada (Passo Aberto B)
BigHero_Layout_Walk2:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$2C,$30, 16,32,$2E,$30
    .byte 0,48,$4C,$30, 16,48,$4E,$30

; FRAME 3: Estado de Dano / Hitstun
BigHero_Layout_Hurt:
    .byte 0, 0,$80,$30, 16, 0,$82,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$40,$30, 16,32,$42,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

BigHero_Layout_Weapon0:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$A4,$30, 16,32,$A6,$30
    .byte 0,48,$60,$30, 16,48,$62,$30


BigHero_Layout_Weapon1:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$A4,$30, 16,32,$A6,$30
    .byte 0,48,$C8,$30, 16,48,$CA,$30

BigHero_Layout_Weapon2:
    .byte 0, 0,$00,$30, 16, 0,$02,$30
    .byte 0,16,$20,$30, 16,16,$22,$30
    .byte 0,32,$A4,$30, 16,32,$A6,$30
    .byte 0,48,$4C,$30, 16,48,$4E,$30



; FRAME: Herói Atacando - Preparação (Weapon Melee_Frame = 0)
BigHero_Layout_Attack_Frame0:
    .byte <(-2), 0,$00,$30, 14, 0,$02,$30
    .byte <(-2),16,$20,$30, 14,16,$22,$30
    .byte 0,32,$8C,$30, 16,32,$8E,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME: Herói Atacando - Janela de Impacto / Dano (Weapon Melee_Frame = 1)
BigHero_Layout_Attack_Frame1:
    .byte 3, 0,$00,$30, 19, 0,$02,$30
    .byte 3,16,$20,$30, 19,16,$22,$30
    .byte 0,32,$AC,$30, 16,32,$AE,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME: Herói Atacando - Recuperação / Cooldown (Weapon Melee_Frame = 2)
BigHero_Layout_Attack_Frame2:
    .byte <(-2), 0,$00,$30, 14, 0,$02,$30
    .byte <(-2),16,$20,$30, 14,16,$22,$30
    .byte 0,32,$8C,$30, 16,32,$8E,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME: Morrendo 0 (Herói atingido / colapso)
BigHero_Layout_Dying0:
    .byte <(-2), 0,$80,$30, 14, 0,$82,$30
    .byte <(-2),16,$20,$30, 14,16,$22,$30
    .byte 0,32,$8C,$30, 16,32,$8E,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME: Morrendo 1 (Colapso frame 2)
BigHero_Layout_Dying1:
    .byte 3, 0,$80,$30, 19, 0,$82,$30
    .byte 3,16,$20,$30, 19,16,$22,$30
    .byte 0,32,$AC,$30, 16,32,$AE,$30
    .byte 0,48,$60,$30, 16,48,$62,$30

; FRAME: Morto (Herói deitado de barriga para cima no chão - 64x32)
BigHero_Layout_Dead:
    .byte <(-16),32,$08,$30, <(-16),48,$28,$30   ; Cabeça (esq/dir)
    .byte      0,32,$0A,$30,      0,48,$2A,$30   ; Tronco superior (esq/dir)
    .byte     16,32,$48,$30,     16,48,$68,$30   ; Barriga (esq/dir)
    .byte     32,32,$4A,$30,     32,48,$6A,$30   ; Pés (esq/dir)



; FRAME: Estrela 0 (Arranque - Diagonal Normal, sobe -4px)
BigHero_Layout_Dodge0:
    .byte 16, <(4),$04,$30, 32, <(4),$06,$30
    .byte 16,    20,$24,$30, 32,    20,$26,$30
    .byte 0,    28,$44,$30, 16,    28,$46,$30
    .byte 0,    44,$64,$30, 16,    44,$66,$30

; FRAME: Estrela 1 (Topo do Giro - Flip Vertical $80 -> $B0, sobe -8px)
BigHero_Layout_Dodge1:
    .byte 0, <(-8),$64,$B0, 16, <(-8),$66,$B0
    .byte 0,     8,$44,$B0, 16,     8,$46,$B0
    .byte 16,    16,$24,$B0, 32,    16,$26,$B0
    .byte 16,    32,$04,$B0, 32,    32,$06,$B0

; FRAME: Estrela 2 (Descida - Flip H+V $C0 -> $F0, sobe -4px)
BigHero_Layout_Dodge2:
    .byte 16, <(4),$66,$F0, 32, <(4),$64,$F0
    .byte 16,    20,$46,$F0, 32,    20,$44,$F0
    .byte 0,    28,$26,$F0, 16,    28,$24,$F0
    .byte 0,    44,$06,$F0, 16,    44,$04,$F0

; FRAME: Estrela 3 (Aterrissagem - Diagonal Normal, no chão 0px)
BigHero_Layout_Dodge3:
    .byte 0,  0,$04,$30, 16,  0,$06,$30
    .byte 0, 16,$24,$30, 16, 16,$26,$30
    .byte <(-16), 24,$44,$30, 0, 24,$46,$30
    .byte <(-16), 40,$64,$30, 0, 40,$66,$30


; FRAME: Defesa (Segurando L - tiles 80,82, A0,A2, A4,A6, C4,C6)
BigHero_Layout_Defend:
    .byte 0, 0,$80,$30, 16, 0,$82,$30
    .byte 0,16,$A0,$30, 16,16,$A2,$30
    .byte 0,32,$A4,$30, 16,32,$A6,$30
    .byte 0,48,$C4,$30, 16,48,$C6,$30


.segment "CODE"

;-------------------------------------------------------------------------------
;   DrawBigHero
;-------------------------------------------------------------------------------
.proc DrawBigHero
        sep #$20
        .a8

        LDA Rave_Mode_Active
        beq @CheckDeadState
        jmp SkipHeroDraw
@CheckDeadState:

        ; --- 0. PRIORIDADE ABSOLUTA: MORTE ---
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        bne @CheckDying
        
        LDY #.loword(BigHero_Layout_Dead)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw

@CheckDying:
        sep #$20
        .a8
        cmp #STATE_DYING
        bne @CheckSuperKnockback

        lda BigHero + BigHeroStruct::Dying_Anim_Frame
        beq @DrawDeadFrame0
        ldy #.loword(BigHero_Layout_Dying1)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw

@DrawDeadFrame0:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Dying0)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw

@CheckSuperKnockback:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::SuperKnock_Timer
        beq @CheckHurtState

        ldy #.loword(BigHero_Layout_Dead)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw

@CheckHurtState:
        sep #$20
        .a8
        ; --- PIPELINE DE SELEÇÃO DE ANIMAÇÃO HIERÁRQUICA ---
        ; 1. Estado de Dano / Hitstun
        lda BigHero + BigHeroStruct::HurtTimer
        beq @CheckDodgeState

        ldy #.loword(BigHero_Layout_Hurt)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw


@CheckDodgeState:
        sep #$20
        .a8
        ; 1.5 Estado de Estrela / Evasão (4 fases de 4 frames)
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        bne @CheckDefendState

        lda BigHero + BigHeroStruct::Dodge_Timer
        cmp #13
        bcs @DrawDodge0                 ; Frames 16..13: Arranque
        cmp #9
        bcs @DrawDodge1                 ; Frames 12..9:  Topo invertido
        cmp #5
        bcs @DrawDodge2                 ; Frames 8..5:   Descida

@DrawDodge3:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Dodge3) ; Frames 4..1: Aterrissagem
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw
@DrawDodge0:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Dodge0)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw
@DrawDodge1:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Dodge1)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw
@DrawDodge2:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Dodge2)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw

@CheckDefendState:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEFENDING
        bne @CheckAttackState

        ldy #.loword(BigHero_Layout_Defend)
        sty z:DP_HERO_LAYOUT_PTR
        jmp @StartDraw


@CheckAttackState:
        sep #$20
        .a8
        ; 2. Nova Sub-árvore: O Herói está executando um golpe corporal?
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @CheckMovementNormal        ; Se desarmado, não há porretada possível

        ; Preserva X da OAM para não chipar o preenchimento gráfico principal
        phx
        jsr LoadActiveWeaponToY         ; Devolve o slot ativo em Y
        cpy #0
        bne @ValidateWeaponTimer
        plx
        bra @CheckMovementNormal        ; Falha de segurança: vai pro normal se Y for nulo

@ValidateWeaponTimer:
        sep #$20
        .a8
        lda a:WeaponStruct::Melee_Timer, y
        beq @NoAttackActive             ; Timer zerado -> não está atacando, usa pose armada padrão

        ; --- SINCRONISMO ATÔMICO DE ANIMAÇÃO: Herói casado com a Arma ---
        lda a:WeaponStruct::Melee_Frame, y ; Lê frame 0, 1 ou 2 diretamente da struct da arma
        plx                             ; Restaura X OAM antes do desvio gráfico
        
        cmp #0
        beq @HeroAttack0
        cmp #1
        beq @HeroAttack1
        
@HeroAttack2:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Attack_Frame2)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@HeroAttack0:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Attack_Frame0)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@HeroAttack1:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Attack_Frame1)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw

@NoAttackActive:
        sep #$20
        .a8
        plx                             ; Restaura X OAM limpo
        
        ; 3. ÁRVORE DE ANIMAÇÃO ARMADO / REPOUSO COM ARMA
        lda BigHero + BigHeroStruct::Anim_Frame
        cmp #0
        beq @WeaponIdle
        cmp #1
        beq @WeaponWalk1
        cmp #2
        beq @WeaponWalk2

@WeaponIdle:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Weapon0)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@WeaponWalk1:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Weapon1)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@WeaponWalk2:
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Weapon2)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw

@CheckMovementNormal:
        sep #$20
        .a8
        ; --- 4. ÁRVORE DE ANIMAÇÃO DESARMADO ---
        lda BigHero + BigHeroStruct::Anim_Frame
        cmp #0
        beq @Idle
        cmp #1
        beq @Walk1
        cmp #2
        beq @Walk2

@Idle: 
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Idle)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@Walk1: 
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Walk)
        sty z:DP_HERO_LAYOUT_PTR
        bra @StartDraw
@Walk2: 
        sep #$20
        .a8
        ldy #.loword(BigHero_Layout_Walk2)
        sty z:DP_HERO_LAYOUT_PTR

@StartDraw:
        sep #$20
        .a8
        ; --- FLICKER DE INVENCIBILIDADE (Pisca a cada frame durante HurtTimer) ---
        lda BigHero + BigHeroStruct::HurtTimer
        beq @DrawHeroBody
        and #%00000001
        beq SkipHeroDraw               ; Em frames pares do HurtTimer, pula o desenho!

@DrawHeroBody:
        sep #$20
        .a8
        ; Calcula Screen_X base do herói em 16-bit: World_X - Camera_X
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        sta z:DP_TEMP_06_WORD           ; DP_TEMP_06_WORD (2 bytes) = Screen_X do herói!
        sep #$20
        .a8

        ldy #$0000              

DrawLoop:
        sep #$20
        .a8
        ; --- EIXO X (Com suporte a espelhamento) ---
        lda BigHero + BigHeroStruct::Facing
        beq @NoXFlip

        lda #16
        sec
        sbc (DP_HERO_LAYOUT_PTR),y
        bra @ApplyXPos

@NoXFlip:
        sep #$20
        .a8
        lda (DP_HERO_LAYOUT_PTR),y

@ApplyXPos:
        ; Soma offset (com extensão de sinal para offsets negativos como -2!)
        rep #$20
        .a16
        and #$00FF
        cmp #$0080
        bcc @PositiveOffset
        ora #$FF00                      ; Estende sinal se offset >= 128 (-2 -> $FFFE)
@PositiveOffset:
        rep #$20
        .a16
        clc
        adc z:DP_TEMP_06_WORD           ; Soma com Screen_X do herói
        sep #$20
        .a8
        sta OAMMIRROR, x                ; Grava byte baixo na OAM (0..255)
        inx
        iny

        ; --- EIXO Y ---
        ; --- EIXO Y (Subtraindo altura Z virtual do chão) ---
        lda BigHero + BigHeroStruct::Y_Pos
        sec
        sbc BigHero + BigHeroStruct::Z_Pos      ; Eleva o sprite conforme Z_Pos (0 se no chão)
        clc
        adc (DP_HERO_LAYOUT_PTR),y
        sta OAMMIRROR, x
        inx
        iny                     
                  

        ; --- TILE ID ---
        lda (DP_HERO_LAYOUT_PTR),y
        sta OAMMIRROR, x
        inx
        iny                     

        ; --- ATRIBUTOS ---
        lda (DP_HERO_LAYOUT_PTR),y
        sta z:DP_TEMP_00                       
        
        lda BigHero + BigHeroStruct::Facing
        beq @WriteAttributes            
        
        lda z:DP_TEMP_00
        eor #$40                        
        sta z:DP_TEMP_00

@WriteAttributes:
        sep #$20
        .a8
        lda z:DP_TEMP_00
        ora #$10
        sta OAMMIRROR, x
        inx
        iny                     

        cpy #32
        bne DrawLoop
SkipHeroDraw:
        sep #$20
        .a8
        rts
.endproc


;-------------------------------------------------------------------------------
;   UpdateHeroDyingState (Espelho exato de UpdateDyingState do MeleeCrab.s)
;-------------------------------------------------------------------------------
.proc UpdateHeroDyingState
        sep #$20
        .a8
        ; Desliza suavemente para trás enquanto morre (efeito arremesso)
        lda BigHero + BigHeroStruct::Facing
        bne @SlideRight                 ; Se olhando para esquerda (1), desliza para direita

@SlideLeft:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        beq @DoneSlide
        dec BigHero + BigHeroStruct::X_Pos
        bra @DoneSlide

@SlideRight:
        rep #$20
        .a16
        inc BigHero + BigHeroStruct::X_Pos

@DoneSlide:
        sep #$20
        .a8

        ; Alterna animação de morte
        dec BigHero + BigHeroStruct::Dying_Anim_Timer
        bne @CheckTotalTime

        lda #6
        sta BigHero + BigHeroStruct::Dying_Anim_Timer
        lda BigHero + BigHeroStruct::Dying_Anim_Frame
        eor #$01
        sta BigHero + BigHeroStruct::Dying_Anim_Frame

@CheckTotalTime:
        sep #$20
        .a8
        inc BigHero + BigHeroStruct::Dying_Timer
        lda BigHero + BigHeroStruct::Dying_Timer
        cmp #25                         ; 25 ticks em slow-mo (~1.6s reais)
        bcc @StillDying

        lda #STATE_DEAD
        sta BigHero + BigHeroStruct::State

@StillDying:
        sep #$20
        .a8
        rts
.endproc


;-------------------------------------------------------------------------------
;   MoveBigHero
;-------------------------------------------------------------------------------
.proc MoveBigHero
        sep #$20
        .a8
        ; =====================================================================
        ; 0. FILTRO DE ESTADO DE MORTE (Bloqueia controles, física e hurtbox)
        ; =====================================================================
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEAD
        bne @CheckHeroDying
        stz BigHero + BigHeroStruct::Hurtbox_Active
        rts

@CheckHeroDying:
        sep #$20
        .a8
        cmp #STATE_DYING
        bne @HeroAlive
        stz BigHero + BigHeroStruct::Hurtbox_Active
        jsr UpdateHeroDyingState
        rts

@HeroAlive:
        sep #$20
        .a8
        ; Decrementa cooldown da estrela se ativo
        lda BigHero + BigHeroStruct::Dodge_Cooldown
        beq @CheckActiveDodge
        dec BigHero + BigHeroStruct::Dodge_Cooldown

@CheckActiveDodge:
        sep #$20
        .a8
        ; Se estiver sofrendo Super Knockback (80px), executa deslize e bloqueia D-Pad
        lda BigHero + BigHeroStruct::SuperKnock_Timer
        beq @CheckDodgeState
        jsr UpdateHeroSuperKnockback
        jmp ProcessarArrastePipeline

@CheckDodgeState:
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        bne @NotDodgingNow
        jsr UpdateHeroDodgeState
        jmp ProcessarArrastePipeline

@NotDodgingNow:
        sep #$20
        .a8
        stz z:DP_TEMP_02               ; Rascunho na DP ($02): 0 = Parado, 1 = Em movimento


        ; =====================================================================
        ; DEFESA (SEGURAR BOTÃO L): Bloqueia dano, movimento e ataques
        ; =====================================================================
        lda BigHero + BigHeroStruct::HurtTimer
        bne @CheckReleaseDefend         ; Em hitstun não entra em defesa

        rep #$20
        .a16
        lda JOYHELD1
        and #L_BUTTON
        sep #$20
        .a8
        beq @CheckReleaseDefend

        ; Não interrompe o meio de um golpe armado em andamento
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @EnterDefendState

        phx
        phy
        jsr LoadActiveWeaponToY
        cpy #0
        beq @PopEnterDefend
        lda a:WeaponStruct::Melee_Timer, y
        beq @PopEnterDefend
        ply
        plx
        bra @CheckReleaseDefend

@PopEnterDefend:
        ply
        plx

@EnterDefendState:
        lda #STATE_DEFENDING
        sta BigHero + BigHeroStruct::State
        stz BigHero + BigHeroStruct::Anim_Frame
        jmp ProcessarArrastePipeline    ; Mantém arma sincronizada e pula D-Pad/ataques

@CheckReleaseDefend:
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DEFENDING
        beq @ContinueBTrigger
        jmp @CheckDodgeTrigger          

@ContinueBTrigger:    
        lda #STATE_WALKING
        sta BigHero + BigHeroStruct::State

@CheckDodgeTrigger:                    

        ; =====================================================================
        ; GATILHO DO BOTÃO B (ESTRELA / EVASÃO) + DODGE CANCEL NO RECOVERY
        ; =====================================================================
        lda BigHero + BigHeroStruct::HurtTimer
        bne @SkipDodgeTrigger           ; Não pode dar estrela enquanto toma hitstun

        lda BigHero + BigHeroStruct::Dodge_Cooldown
        bne @SkipDodgeTrigger           ; Ainda em recarga

        rep #$20
        .a16
        lda JOYTRIGGER1
        and #B_BUTTON
        sep #$20
        .a8
        beq @SkipDodgeTrigger

        ; Se estiver atacando com arma, só permite cancelar no RECOVERY (Melee_Timer < 6)
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @StartDodgeAction

        phx
        phy
        jsr LoadActiveWeaponToY
        cpy #0
        beq @PopAndStartDodge

        lda a:WeaponStruct::Melee_Timer, y
        beq @PopAndStartDodge           ; Não estava atacando -> libera estrela
        cmp #6
        bcs @AbortDodgeDuringAttack     ; Ainda em startup/active (>= 6) -> bloqueia cancel

        ; --- DODGE CANCEL: Cancela o recovery do golpe e desliga a hitbox! ---
        lda #0
        sta a:WeaponStruct::Melee_Timer, y
        sta a:WeaponStruct::Melee_Frame, y
        sta a:WeaponStruct::Hitbox_Active, y

@PopAndStartDodge:
        sep #$20
        .a8
        ply
        plx
        bra @StartDodgeAction

@AbortDodgeDuringAttack:
        sep #$20
        .a8
        ply
        plx
        bra @SkipDodgeTrigger

@StartDodgeAction:
        ; Atualiza direção caso o jogador segure Esquerda/Direita junto com B
        rep #$20
        .a16
        lda JOYHELD1
        and #RIGHT_BUTTON
        beq @CheckDodgeInitLeft
        sep #$20
        .a8
        stz BigHero + BigHeroStruct::Facing
        bra @CommitDodgeInit

@CheckDodgeInitLeft:
        rep #$20
        .a16
        lda JOYHELD1
        and #LEFT_BUTTON
        sep #$20
        .a8
        beq @CommitDodgeInit
        lda #1
        sta BigHero + BigHeroStruct::Facing


@CommitDodgeInit:
        sep #$20
        .a8
        lda #STATE_DODGING
        sta BigHero + BigHeroStruct::State
        lda #DODGE_DURATION
        sta BigHero + BigHeroStruct::Dodge_Timer
        stz BigHero + BigHeroStruct::Hurtbox_Active
        jsr UpdateHeroDodgeState
        jmp ProcessarArrastePipeline

@SkipDodgeTrigger:
        sep #$20
        .a8
        ; =====================================================================
        ; FILTRO DE SEGURANÇA: SE ESTIVER BATENDO, BLOQUEIA ENTRADA DO D-PAD
        ; =====================================================================
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @StartMovementPhysics       ; Se estiver desarmado, pula direto para a física normal

        ; Salva registradores para não corromper a Main.s
        phx
        phy
        jsr LoadActiveWeaponToY         ; Busca o slot da arma atual em Y
        cpy #0
        beq @RestoreAndMove             ; Proteção se o ponteiro falhar

        lda a:WeaponStruct::Melee_Timer, y
        beq @RestoreAndMove             ; Se o timer for 0 (não está batendo), libera movimento

        ; --- IMPACTO CINÉTICO: Está batendo! Ignora o D-Pad e vai direto pro fim ---
        ply                             ; Limpa a pilha antes de saltar
        plx
        stz BigHero + BigHeroStruct::Anim_Frame ; Força pés estáticos no chão ao golpear
        jmp ProcessarArrastePipeline   ; Salta direto para manter o arraste da arma ativo

@RestoreAndMove:
        sep #$20
        .a8
        ply                             ; Restaura o contexto antes de rodar o D-Pad
        plx


@StartMovementPhysics:
       
       
        ; Dispara som de teste apenas no clique (borda de subida) do botao A
        rep #$20
        .a16
        lda JOYTRIGGER1
        and #A_BUTTON
        sep #$20
        .a8
        beq @CheckRunHeld

        lda #SFX_WOOD_HIT
        jsr PlaySFX

@CheckRunHeld:
        sep #$20
        .a8
        ; --- CONFIGURAÇÃO PADRÃO DE VELOCIDADE ---
        lda #SPRITE_SPEED
        sta HOR_SPEED
        sta VER_SPEED

        rep #$20                
        .a16
        lda JOYHELD1
        and #A_BUTTON
        beq @CheckRight


        sep #$20                
        .a8
        lda #(SPRITE_SPEED + SPRITE_SPEED)
        sta HOR_SPEED
        sta VER_SPEED


@CheckRight:
        rep #$20                
        .a16
        lda JOYHELD1
        and #RIGHT_BUTTON
        beq @CheckLeft

        sep #$20                
        .a8
@MoveRight:
        sep #$20
        .a8
        LDA #1
        sta z:DP_TEMP_02               ; Ativa flag de movimento
        stz BigHero + BigHeroStruct::Facing     

        rep #$20
        .a16
        ; Calcula borda direita visível da câmera (Camera_X + 256 - 32)
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 32)
        sta z:DP_TEMP_00

        lda HOR_SPEED
        and #$00FF
        clc
        adc BigHero + BigHeroStruct::X_Pos
        cmp z:DP_TEMP_00                ; Não deixa passar da borda direita da tela!
        bcc @CheckWorldRightMove
        lda z:DP_TEMP_00

@CheckWorldRightMove:
        rep #$20
        .a16
        cmp #(WORLD_RIGHT - 32)         ; Limite direito absoluto da fase (2016)
        bcc @SaveRightX
        lda #(WORLD_RIGHT - 32)

@SaveRightX:
        rep #$20
        .a16
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        jsr UpdateHeroCamera
        bra @CheckUp


@CheckLeft:
        rep #$20                
        .a16
        lda JOYHELD1
        and #LEFT_BUTTON
        beq @CheckUp

        sep #$20                
        .a8
@MoveLeft:
        sep #$20
        .a8
        lda #$01
        sta BigHero + BigHeroStruct::Facing
        sta z:DP_TEMP_02               ; Flag de movimento

        rep #$20
        .a16
        lda HOR_SPEED
        and #$00FF
        sta z:DP_TEMP_00                ; Guarda velocidade em 16-bit

        ; Comparação unsigned segura antes de subtrair (evita underflow de 16 bits)
        lda BigHero + BigHeroStruct::X_Pos
        cmp z:DP_TEMP_00                ; X_Pos >= velocidade?
        bcs @DoSubLeft
        lda #0                          ; Satura na parede esquerda da fase (X = 0)
        bra @SaveLeftX

@DoSubLeft:
        rep #$20
        .a16
        sec
        sbc z:DP_TEMP_00

@SaveLeftX:
        rep #$20
        .a16
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        jsr UpdateHeroCamera


@CheckUp:
        rep #$20                
        .a16
        lda JOYHELD1
        and #UP_BUTTON
        beq @CheckDown

        sep #$20                
        .a8
@MoveUp:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        sec
        sbc VER_SPEED               
        sta BigHero + BigHeroStruct::Y_Pos
        lda #1
        sta z:DP_TEMP_02               ; Ativa flag de movimento

@CheckDown:
        rep #$20                
        .a16
        LDA JOYHELD1
        and #DOWN_BUTTON
        beq @CheckSuperTrigger        

        sep #$20                
        .a8
@MoveDown:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc VER_SPEED                       
        sta BigHero + BigHeroStruct::Y_Pos
        lda #1
        sta z:DP_TEMP_02               ; Ativa flag de movimento


@CheckSuperTrigger:
        sep #$20                        ; ◄ GARANTE LEITURA DE 8 BITS PARA Super_Meter!
        .a8
        lda BigHero + BigHeroStruct::Super_Meter
        cmp #HERO_SUPER_MAX
        bcc @CheckReserveButton           ; Barra ainda não encheu (0..7)

        rep #$20
        .a16
        lda JOYHELD1
        and #(X_BUTTON | Y_BUTTON)
        cmp #(X_BUTTON | Y_BUTTON)      ; Ambos X e Y pressionados simultaneamente?
        bne @NoSuperCombo

        lda JOYTRIGGER1
        and #(X_BUTTON | Y_BUTTON)      ; Pelo menos um foi apertado neste frame?
        beq @NoSuperCombo

        sep #$20
        .a8
        ; Consome a barra imediatamente e inicia a Intro ("LET'S HAVE A TECHNO PARTY!")
        stz BigHero + BigHeroStruct::Super_Meter
        lda #1
        sta HUD_Dirty_Flag
        sta Go_Quote_Mode               ; Modo 1 = "LET'S HAVE A TECHNO PARTY!"
        lda #150                        ; 150 frames = 2.5s de aviso antes da Rave
        sta Super_Intro_Timer
        sta Go_Sign_Timer

        jmp @PickupDone                 ; Pula pickup/ataque normal para não dropar arma!



@NoSuperCombo:
        sep #$20
        .a8

@CheckReserveButton:
        lda Super_Intro_Timer
        bne @CheckPickupButton
        lda Rave_Mode_Active
        bne @CheckPickupButton

        rep #$20
        .a16
        lda JOYTRIGGER1
        and #R_BUTTON
        sep #$20
        .a8
        beq @CheckPickupButton

        jsr HandleReserveContainerSwap
        JMP @PickupDone
        
@CheckPickupButton:
        rep #$20                    
        .a16
        lda JOYTRIGGER1             
        and #X_BUTTON                  
        beq @CheckAttackButton             

        sep #$20                    
        .a8
        
        ; --- 1. GUARDA O ID ANTERIOR PARA TESTAR SE HOUVE AÇÃO ---
        LDA BigHero + BigHeroStruct::Current_Weapon_ID
        sta z:DP_TEMP_01                ; Backup do ID anterior

        ldx #0
@PickupLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @CheckAttackButton

        phx
        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8

        jsr CheckWeaponPickup
        plx

        ; Se o ID mudou (coletou ou dropou), encerra o frame imediatamente
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp z:DP_TEMP_01
        bne @CheckAttackButton

        inx
        inx
        bra @PickupLoop


@CheckAttackButton:                  
        rep #$20
        .a16
        lda JOYTRIGGER1             
        and #Y_BUTTON               
        beq @PickupDone             

        sep #$20                    
        .a8
        
        rep #$20
        .a16
        inc Stage_Attacks_Total
        sep #$20
        .a8



        ; === FILTRO DE SEGURANÇA CONTRA ATAQUE FANTASMA ===
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @PickupDone

        ; Localiza com segurança qual slot físico de arma está na mão do herói em Y
        jsr LoadActiveWeaponToY
        cpy #0
        beq @PickupDone

        
        ; === NOVO FILTRO DE COMPORTAMENTO MELEE vs THROW ===
        ; Se o herói estiver segurando a madeira (WEAPON_ID_WOOD = 3), pula o arremesso!
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_WOOD             
        beq @DispararAtaqueMelee 
        cmp #WEAPON_ID_PISTOL             
        beq @DispararAtaqueFire 
        cmp #WEAPON_ID_CHAIN             
        beq @DispararAtaqueMelee        

@Arremessar:
        sep #$20
        .a8
        ; Se for Pedra ou Martelo, segue o fluxo de esvaziar inventário e arremessar
        lda #WEAPON_ID_UNARMED
        sta BigHero + BigHeroStruct::Current_Weapon_ID
        jsr ProcessWeaponAttack     
        bra @PickupDone

@DispararAtaqueMelee:
        sep #$20
        .a8
        ; Se for madeira, NÃO limpa o inventário (ela fica na mão) e chama o ataque físico
@RolarDado:
        sep #$20
        .a8
        jsr rand            ; Retorna valor em A (8-bits)
        and #$03            ; Isola os dois primeiros bits (Gera valores: 0, 1, 2 ou 3)
        cmp #3              ; O resultado deu 3?
        beq @RolarDado      ; Se for IGUAL a 3, rejeita e rola de novo imediatamente!

        sta a:WeaponStruct::Anim_Variation, y 
        
        jsr ProcessMeleeAttack
        bra @PickupDone


@DispararAtaqueFire:
        sep #$20
        .a8
        jsr ProcessFireAttack
        bra @PickupDone


@PickupDone:
        sep #$20                    
        .a8

        ; === ENGINE DE ATUALIZAÇÃO DO ANIM_FRAME DO PROTAGONISTA ===
        lda z:DP_TEMP_02              ; Carrega o estado de movimento lido do D-Pad
        bne @UpdateWalkAnimation

        ; Se não está se movendo, força o frame de Idle (0) imediatamente
        stz BigHero + BigHeroStruct::Anim_Frame
        bra ProcessarArrastePipeline

@UpdateWalkAnimation:
        sep #$20
        .a8
        ; Taxa de amostragem: Só alterna o passo a cada N frames globais do clock da PPU
        lda FrameCounter
        and #(WALK_ANIM_SPEED - 1) ; Filtra o bit operacional (Módulo 8)
        bne ProcessarArrastePipeline

        ; Avança dinamicamente entre Passo 1 e Passo 2
        lda BigHero + BigHeroStruct::Anim_Frame
        cmp #1
        beq @SetPasso2

@SetPasso1:
        sep #$20
        .a8
        lda #1
        sta BigHero + BigHeroStruct::Anim_Frame
        bra ProcessarArrastePipeline

@SetPasso2:
        sep #$20
        .a8
        lda #2
        sta BigHero + BigHeroStruct::Anim_Frame

ProcessarArrastePipeline:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq MoveDone
        
        jsr LoadActiveWeaponToY
        ldy z:DP_HERO_OAM_BACKUP     

@ProcessarArraste:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Facing
        bne @ArrasteEsquerda

@ArrasteDireita:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #16
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8
        bra @AjustarY

@ArrasteEsquerda:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #1
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8

@AjustarY:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #24                      
        sta a:WeaponStruct::Y_Pos, y 

MoveDone:
        ; --- SISTEMA DE MANUTENÇÃO DE GEOMETRIA & INVENCIBILIDADE ---
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sta BigHero + BigHeroStruct::Hurtbox_X1
        clc
        adc #32
        sta BigHero + BigHeroStruct::Hurtbox_X2
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::Y_Pos
        sta BigHero + BigHeroStruct::Hurtbox_Y1
        clc
        adc #64
        sta BigHero + BigHeroStruct::Hurtbox_Y2

        ; 1. Se estiver dando estrela, mantém a invencibilidade definida por UpdateHeroDodgeState
        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        beq @KeepDodgeInvuln

        ; 2. Se estiver em HurtTimer (dano), mantém invulnerável
        lda BigHero + BigHeroStruct::HurtTimer
        beq @Vulnerable                 ; Se o timer for 0, ele está normal. Vai para vulnerável.

        dec BigHero + BigHeroStruct::HurtTimer
        stz BigHero + BigHeroStruct::Hurtbox_Active
        stz BigHero + BigHeroStruct::Anim_Frame ; Trava pernas estáticas se atingido
@KeepDodgeInvuln:
        sep #$20
        .a8
        rts

@Vulnerable:
        sep #$20
        .a8
        lda #$01
        sta BigHero + BigHeroStruct::Hurtbox_Active
        rts
.endproc

;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   CalcSuperKnockParabolaY
;   Calcula Altura_Y = (t * (32 - t) * 11) >> 7  (Parábola exata: T=32, H=22px)
;   Retorna em A (8-bit) a altura em pixels acima do chão (0..22).
;   NÃO usa DP_TEMP e NÃO altera Y_Pos (ignora clamp da rua).
;-------------------------------------------------------------------------------
.proc CalcSuperKnockParabolaY
        sep #$20
        .a8

        lda BigHero + BigHeroStruct::SuperKnock_Timer
        beq @ZeroHeight
        cmp #32
        bcs @ZeroHeight

        sta $4202                       ; Multiplicando A = t (1..31)
        lda #32
        sec
        sbc BigHero + BigHeroStruct::SuperKnock_Timer
        sta $4203                       ; Multiplicando B = (32 - t)

        nop
        nop
        nop
        nop

        rep #$20
        .a16
        lda $4216                       ; A = x = t * (32 - t) (máx 256)
        tax                             ; X = x

        asl a                           ; A = 2x
        pha                             ; Salva 2x na pilha
        asl a                           ; A = 4x
        asl a                           ; A = 8x
        clc
        adc 1,s                         ; A = 8x + 2x = 10x
        sta 1,s                         ; Substitui topo da pilha por 10x
        txa                             ; A = x
        clc
        adc 1,s                         ; A = 11x
        ply                             ; Limpa pilha

        ; Divide por 64 (>> 6) -> altura máxima de 44 pixels
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a

        sep #$20
        .a8
        rts

@ZeroHeight:
        lda #0
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateHeroSuperKnockback
;   Controla timer (32 frames), movimento horizontal (160px @ 5px/frame),
;   Wall-Bounce e acompanhamento da câmera em tempo real.
;-------------------------------------------------------------------------------
.proc UpdateHeroSuperKnockback
        sep #$20
        .a8

        ; 1. Decrementa timer (32 -> 0)
        dec BigHero + BigHeroStruct::SuperKnock_Timer

        ; 2. Calcula altura Z da parábola (0..22px) e grava na struct
        jsr CalcSuperKnockParabolaY
        sta BigHero + BigHeroStruct::Z_Pos

        ; 3. Aplica deslocamento horizontal (5 px/frame = 160px em 32 frames) + Bounce
        lda BigHero + BigHeroStruct::SuperKnock_Dir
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
        adc #DODGE_SPEED_X              ; 5 px/frame
        cmp z:DP_TEMP_00
        bcc @SaveX

        ; Bateu na parede direita: trava na borda e faz Wall-Bounce
        lda z:DP_TEMP_00
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        lda #1
        sta BigHero + BigHeroStruct::SuperKnock_Dir
        lda BigHero + BigHeroStruct::Facing
        eor #$01
        sta BigHero + BigHeroStruct::Facing
        jsr UpdateHeroCamera
        rts

@PushLeft:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #SCREEN_LEFT
        sta z:DP_TEMP_00

        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #DODGE_SPEED_X              ; 5 px/frame
        bcc @WallBounceLeft
        cmp z:DP_TEMP_00
        bcs @SaveX

@WallBounceLeft:
        rep #$20
        .a16
        ; Bateu na parede esquerda: trava na borda e faz Wall-Bounce
        lda z:DP_TEMP_00
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        stz BigHero + BigHeroStruct::SuperKnock_Dir
        lda BigHero + BigHeroStruct::Facing
        eor #$01
        sta BigHero + BigHeroStruct::Facing
        jsr UpdateHeroCamera
        rts

@SaveX:
        rep #$20
        .a16
        sta BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        jsr UpdateHeroCamera
        rts
.endproc
;-------------------------------------------------------------------------------
;   UpdateHeroDodgeState
;   Executa o deslocamento de 80px (16 frames x 5px) + esquiva diagonal Y
;-------------------------------------------------------------------------------
.proc UpdateHeroDodgeState
        sep #$20
        .a8

        ; --- 1. DESLOCAMENTO HORIZONTAL (5 px/frame) ---
        lda BigHero + BigHeroStruct::Facing
        bne @DodgeLeft

@DodgeRight:
        rep #$20
        .a16
        ; Calcula borda direita visível da câmera (Camera_X + 255 - 32)
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 32)
        sta z:DP_TEMP_00

        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #DODGE_SPEED_X
        cmp z:DP_TEMP_00                ; Não deixa dar estrela para fora da tela!
        bcc @CheckWorldRightDodge
        lda z:DP_TEMP_00

@CheckWorldRightDodge:
        rep #$20
        .a16
        cmp #(WORLD_RIGHT - 32)
        bcc @SaveDodgeRightX
        lda #(WORLD_RIGHT - 32)

@SaveDodgeRightX:
        rep #$20
        .a16
        sta BigHero + BigHeroStruct::X_Pos
        bra @DoneDodgeHoriz

@DodgeLeft:
        rep #$20
        .a16
        ; Comparação unsigned segura antes de subtrair DODGE_SPEED_X
        lda BigHero + BigHeroStruct::X_Pos
        cmp #DODGE_SPEED_X
        bcs @DoSubDodgeLeft
        lda #0
        bra @SaveDodgeLeftX

@DoSubDodgeLeft:
        rep #$20
        .a16
        sec
        sbc #DODGE_SPEED_X

@SaveDodgeLeftX:
        rep #$20
        .a16
        sta BigHero + BigHeroStruct::X_Pos

@DoneDodgeHoriz:
        sep #$20
        .a8
        jsr UpdateHeroCamera


        ; --- 2. DESLOCAMENTO VERTICAL 2.5D (±1 px/frame com limites de rua) ---
        rep #$20
        .a16
        lda JOYHELD1
        and #UP_BUTTON
        beq @CheckDodgeDown

        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #(STREET_TOP_Y + 1)
        bcc @UpdateDodgeTimer
        dec BigHero + BigHeroStruct::Y_Pos
        bra @UpdateDodgeTimer

@CheckDodgeDown:
        rep #$20
        .a16
        lda JOYHELD1
        and #DOWN_BUTTON
        beq @UpdateDodgeTimer

        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #STREET_BOTTOM_Y
        bcs @UpdateDodgeTimer
        inc BigHero + BigHeroStruct::Y_Pos

@UpdateDodgeTimer:
        sep #$20
        .a8
        ; --- 3. JANELA DE INVENCIBILIDADE (Frames 16..4 = Invencível, 3..1 = Vulnerável) ---
        dec BigHero + BigHeroStruct::Dodge_Timer
        lda BigHero + BigHeroStruct::Dodge_Timer
        beq @EndDodge

        cmp #4
        bcs @StillInvincible
        lda #$01                        ; Últimos 3 frames: vulnerável na aterrissagem
        sta BigHero + BigHeroStruct::Hurtbox_Active
        rts

@StillInvincible:
        sep #$20
        .a8
        stz BigHero + BigHeroStruct::Hurtbox_Active
        rts

@EndDodge:
        sep #$20
        .a8
        lda #STATE_WALKING
        sta BigHero + BigHeroStruct::State
        lda #DODGE_COOLDOWN
        sta BigHero + BigHeroStruct::Dodge_Cooldown
        lda #$01
        sta BigHero + BigHeroStruct::Hurtbox_Active
        rts
.endproc

;-------------------------------------------------------------------------------
;   CheckWeaponPickup / DropWeapon (Versão Sênior - Troca de Inventário Blindada)
;   Entrada: Y = Endereço absoluto do slot a ser testado (WeaponA..WeaponE)
;-------------------------------------------------------------------------------
.proc CheckWeaponPickup
        sep #$20
        .a8
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @Continue
        jmp @DropWeapon
@Continue:       
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_GROUND
        beq @TestDist
        jmp @Exit


; --- TESTE DE DISTÂNCIA HIERÁRQUICO (AABB) ---
@TestDist:
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc a:WeaponStruct::X_Pos, y
        bcs @DiffXPositive
        eor #$FFFF
        clc
        adc #1
@DiffXPositive:
        rep #$20
        .a16
        CMP #PICKUP_DISTANCE
        sep #$20
        .a8
        bcc @TestDistY
        jmp @Exit

@TestDistY:
        sep #$20
        .a8
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48                         ; Move a âncora de teste da cabeça para a base/pés
        sec
        sbc a:WeaponStruct::Y_Pos, y    ; Compara os pés do Herói com o chão da arma
        bcs @DiffYPositive

        eor #$FF
        clc
        adc #1
@DiffYPositive:
        sep #$20
        .a8
        cmp #PICKUP_DISTANCE
        bcc @DoPickupCheck
        jmp @Exit

@DoPickupCheck:
        sep #$20
        .a8
        ; =====================================================================
        ; SE O HERÓI JÁ ESTIVER SEGURANDO OUTRA ARMA, FORÇA O DROP DELA PRIMEIRO
        ; =====================================================================
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @ApplyNewPickup             ; Se estava desarmado, pula direto para a coleta

        ; Preserva o Y da nova arma que estamos prestes a coletar
        phy                             
        
        ; Localiza qual slot antigo está na mão e força o desequipamento físico dele
        jsr LoadActiveWeaponToY         ; Retorna o slot antigo em Y
        cpy #0
        beq @PopAndPickup               ; Proteção contra ponteiro nulo

        ; Força a arma antiga a ir para o chão de forma limpa
        lda #WEAPON_STATE_GROUND
        sta a:WeaponStruct::Active, y

        ; Configura a posição de soltura da arma antiga rente ao corpo do herói
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48
        sta a:WeaponStruct::Target_Y, y
        sta a:WeaponStruct::Y_Pos, y
        
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #8
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8

@PopAndPickup:
        sep #$20
        .a8
        ply                             ; Recupera o Y da nova arma que o herói está em cima

@ApplyNewPickup:
        sep #$20
        .a8
        ; Executa a coleta da nova arma estritamente
        lda a:WeaponStruct::Weapon_ID, y
        sta BigHero + BigHeroStruct::Current_Weapon_ID
        
        lda #WEAPON_STATE_EQUIPPED
        sta a:WeaponStruct::Active, y
        rts

@DropWeapon:
        sep #$20
        .a8
        ; --- COMPORTAMENTO PADRÃO DE DROP VOLUNTÁRIO (BOTÃO X) ---
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @Exit

        lda #WEAPON_ID_UNARMED
        sta BigHero + BigHeroStruct::Current_Weapon_ID
        
        lda #WEAPON_STATE_GROUND
        sta a:WeaponStruct::Active, y
        
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48
        sta a:WeaponStruct::Target_Y, y
        sta a:WeaponStruct::Y_Pos, y
        
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #8
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8
        
@Exit:
        sep #$20
        .a8
        rts
.endproc

.proc UpdateHeroCamera
        rep #$20
        .a16

        ; Calcula Screen_X atual = X_Pos - Camera_X
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc Camera_X
        bcc @ScrollLeft                 ; Se X_Pos < Camera_X, puxa câmera para esquerda
        cmp #80
        bcc @ScrollLeft                 ; Se Screen_X < 80, puxa câmera para esquerda
        cmp #141
        bcs @ScrollRight                ; Se Screen_X > 140, empurra câmera para direita

        sep #$20
        .a8
        rts

@ScrollRight:
        rep #$20
        .a16
        ; Calcula Camera_X alvo = X_Pos - 140
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #140
        sta z:DP_TEMP_00                ; DP_TEMP_00 = Camera_X ideal

        ; Suaviza o avanço se a câmera estava atrasada (ex: pós-destravamento do GO!)
        sec
        sbc Camera_X
        cmp #(CAMERA_CATCHUP_SPEED + 1)
        bcc @ApplyLockCheck             ; Diferença <= 4px: usa o valor exato sem atraso

        lda Camera_X
        clc
        adc #CAMERA_CATCHUP_SPEED       ; Avança suavemente 4px/frame até alcançar
        sta z:DP_TEMP_00

@ApplyLockCheck:
        lda z:DP_TEMP_00

        ; 1. Verifica trava de onda (Camera_Lock_X; se $FFFF, está livre)
        cmp Camera_Lock_X
        bcc @CheckWorldMax
        lda Camera_Lock_X

@CheckWorldMax:
         rep #$20
        .a16
        ; 2. Verifica limite máximo absoluto da fase (WORLD_RIGHT - 256)
        cmp Stage_Max_Camera_X
        bcc @SaveCamX
        lda Stage_Max_Camera_X
        bra @SaveCamX

@ScrollLeft:
        rep #$20
        .a16
        ; Camera_X = X_Pos - 80 (limitado a 0 - sempre pode voltar!)
        lda BigHero + BigHeroStruct::X_Pos
        cmp #80
        bcs @SubLeft
        lda #0
        bra @SaveCamX
@SubLeft:
        sec
        sbc #80

@SaveCamX:
        sta Camera_X
        sep #$20
        .a8
        rts
.endproc


.proc HandleReserveContainerSwap
        ; 1. Verifica se já existe alguma arma subindo (e valida o ponteiro do contêiner)
        rep #$20
        .a16
        lda #$FFFF
        sta Reserve_Weapon_Ptr
        sep #$20
        .a8

        ldx #0
@ScanPoolLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @ScanDone
        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_TO_CONTAINER
        beq @AbortSwap                  ; Já tem arma subindo -> aguarda terminar
        cmp #WEAPON_STATE_CONTAINER
        bne @NextSlot

        ; Encontrou a arma guardada no contêiner! Atualiza Reserve_Weapon_Ptr
        rep #$20
        .a16
        tya
        sta Reserve_Weapon_Ptr
        sep #$20
        .a8

@NextSlot:
        inx
        inx
        bra @ScanPoolLoop

@AbortSwap:
        rts

@ScanDone:
        ; 2. Verifica se o contêiner possui uma arma guardada
        rep #$20
        .a16
        lda Reserve_Weapon_Ptr
        cmp #$FFFF
        beq @ContainerIsEmpty
        tay                             ; Y = Slot guardado no contêiner
        sep #$20
        .a8

        ; Faz a arma do contêiner cair no centro da tela com gravidade
        lda #WEAPON_STATE_THROWN
        sta a:WeaponStruct::Active, y
        LDA #00
        sta a:WeaponStruct::Speed_X, y
        lda #1
        sta a:WeaponStruct::Speed_Y, y

        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48
        sta a:WeaponStruct::Target_Y, y

        lda #32
        sta a:WeaponStruct::Y_Pos, y

        rep #$20
        .a16
        lda Camera_X
        clc
        adc #120
        sta a:WeaponStruct::X_Pos, y

        lda #$FFFF
        sta Reserve_Weapon_Ptr
        sep #$20
        .a8
        bra @CheckHeroEquippedWeapon

@ContainerIsEmpty:
        sep #$20
        .a8

@CheckHeroEquippedWeapon:
        ; 3. Verifica se o herói está segurando uma arma
        lda BigHero + BigHeroStruct::Current_Weapon_ID
        cmp #WEAPON_ID_UNARMED
        beq @SwapFinished

        jsr LoadActiveWeaponToY
        cpy #0
        beq @ClearHeroHand

        ; Envia a arma equipada para cima até o contêiner
        lda #WEAPON_STATE_TO_CONTAINER
        STA a:WeaponStruct::Active, y
        lda #00
        sta a:WeaponStruct::Melee_Timer, y
        sta a:WeaponStruct::Melee_Frame, y
        sta a:WeaponStruct::Hitbox_Active, y
        sta a:WeaponStruct::Speed_X, y
        lda #<(-7)
        sta a:WeaponStruct::Speed_Y, y

@ClearHeroHand:
        lda #WEAPON_ID_UNARMED
        sta BigHero + BigHeroStruct::Current_Weapon_ID

@SwapFinished:
        rts
.endproc