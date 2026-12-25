.export     MoveMeleeCrab
.export     DrawMeleeCrab
.export     UpdateDyingState
.export     UpdatePreSpawnState
.export     UpdateSpawningState
.export     UpdateWalkAnimation
.export     UpdateMeleeCrabGeometry
.export     ClampEnemyY
.export     UpdateEnemyHurtAndKnockback

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Util.inc"

.segment "RODATA"
WALK_ANIM_SPEED = $08 

PREPARING_ANIM_SPEED = 10
PREPARING_DURATION_FRAMES = 30
PREPARING_MAX_FRAMES = 3

ATTACKING_ANIM_SPEED = 15   
ATTACKING_DURATION_FRAMES = 45
ATTACK_MAX_FRAMES = 2  


SPAWNING_ANIM_SPEED = 15   
SPAWNING_DURATION_FRAMES = 45
SPAWNING_MAX_FRAMES = 2  


ENEMY_ATTACK_DISTANCE = $8   ; Distância de engajamento do ataque da IA. Com  introduçao do Setor de Ataque, esse valor perdeu sentido.  
ENEMY_ATTACK_Y_RANGE  = $08   ; Tolerância no eixo Y para alinhamento tridimensional

ENEMY_HURTBOX_WIDTH  = $10
ENEMY_HURTBOX_HEIGHT = $20     

DYING_DURATION_FRAMES = 72
DYING_ANIM_SPEED      = 15
DYING_MAX_FRAMES      = 2


EMPTY_TILE      = $FF           ; Slot vazio na matriz (ignorado na renderização)

.import BigHero
.import FrameCounter
.import Camera_X
.import HUD_Dirty_Flag



.segment "CODE"
;-------------------------------------------------------------------------------
;   MoveMeleeCrab - ORQUESTRADOR PRINCIPAL
;-------------------------------------------------------------------------------
.proc MoveMeleeCrab
        ;Recupera o índice do inimigo na pilha
        rep #$20                        
        .a16
        lda 3,s                         
        tay                             
        sep #$20                        
        .a8


        LDA a:MeleeCrabStruct::State, y
        CMP #STATE_DEAD
        bne @CheckDying
        rts                 ; Morto: sai imediatamente sem atualizar física ou hurtbox!

@CheckDying:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bne @CheckPreSpawn
        jsr UpdateDyingState
        rts                 ; Enquanto morre, não executa IA nem atualiza hurtbox
       
@CheckPreSpawn:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_PRE_SPAWN
        bne @CheckSpawningState
        jsr UpdatePreSpawnState
        rts                             ; Sai sem atualizar Hurtbox!

@CheckSpawningState:
        cmp #STATE_SPAWNING
        bne CheckHurt
        jsr UpdateSpawningState
        rts                             ; Sai sem atualizar Hurtbox durante o salto!


CheckHurt:
        jsr UpdateEnemyHurtAndKnockback
        bcs Done                        ; Carry Set = estava em hitstun neste frame

@ProcessIA:
        LDA a:MeleeCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @CheckPreparing
        jsr UpdateAttackingState
        bra Done
        
@CheckPreparing:
        cmp #STATE_PREPARING
        bne @CheckResting ;Se nao esta preparando, verifica se está descansando
        jsr UpdatePreparingState ;Esta preparando, atualiza o estado de preparo
        bra Done ;Apos atualizar o estado de preparo, fim

@CheckResting:
        ; Verifica primeiro se o timer já zerou para evitar underflow cíclico
        lda a:MeleeCrabStruct::Resting_Timer, y
        beq @RestingFim                ; Se já for 0, o descanso acabou

        ; Decrementa o timer de descanso com segurança
        sec
        sbc #1
        sta a:MeleeCrabStruct::Resting_Timer, y
        bra @ProcessResting            ; Enquanto for maior que 0, processa o repouso

@RestingFim:
        ; --- QUEBRA DE DEADLOCK: O tempo de descanso acabou! ---
        ; Se o estado ainda for STATE_RESTING, força a volta para STATE_WALKING
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_RESTING
        bne @SegueFluxoCaminhada
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y ;Nao vale a pena atualizar sem checar antes por que atualizar é caro no hardware, entao so atualiza se for necessario
        ; Se é o fim do descanso, vamos caminhar. Segue automaticamente para @SegueFluxoCaminhada

@SegueFluxoCaminhada:
        ; Processa animação de caminhada padrão
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_WALKING
        bne Done ;Se nao estiver caminhando, Sai Fora.
        
        jsr UpdateWalkAnimation
        bra @ExecuteMovement

@ProcessResting:
        JSR UpdateRestingState
        ; Depois de atualizar o estado de descanso, fim


; ExecuteMovement: Aplica movimentação e física do inimigo caminhando. Atacando, preparando ou descansando nao entra aqui.
@ExecuteMovement:
        JSR ApplyEnemyMovement
        JSR ClampEnemyY               ; <-- Aplica o limite de Y logo após mover

Done:
        jsr UpdateMeleeCrabGeometry
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateEnemyHurtAndKnockback - FÍSICA UNIFICADA DE HITSTUN E KNOCKBACK
;   Entrada: Y = Ponteiro da struct MeleeCrabStruct
;   Saída:   Carry Set   = Inimigo estava em hitstun (pular IA neste frame)
;            Carry Clear = HurtTimer == 0 (seguir IA normalmente)
;            Z flag      = Set (beq) se HurtTimer acabou de zerar neste frame!
;-------------------------------------------------------------------------------
.proc UpdateEnemyHurtAndKnockback
        lda a:MeleeCrabStruct::HurtTimer, y                   
        BNE @IsHurt ; Carry Clear se veio do cmp/beq? Cuidado: garante clc abaixo!
        jmp @NotHurt

@IsHurt:
        ; Decrementa o timer de dano
        sec
        sbc #1
        sta a:MeleeCrabStruct::HurtTimer, y
        bne @ApplySlidingKnockback

        ; Timer zerou neste frame: limpa velocidade de arremesso e retorna Z=1, C=1
        lda #0
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        sec
        lda #0                          ; Garante Z=1 para quem quiser resetar State
        rts

@ApplySlidingKnockback:
        lda a:MeleeCrabStruct::Knockback_Vel_X, y
        beq @DoneSlide
        bmi @SlideLeft

@SlideRight:
        rep #$20
        .a16
        and #$00FF
        clc
        adc a:MeleeCrabStruct::X_Pos, y
        sta z:DP_TEMP_00                ; Nova posição X desejada

        sep #$20
        .a8
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        beq @ClampDeathRight            ; Se estiver morrendo, trava na borda visível da tela!

        ; Vivo (super knockback intermediário): pode atravessar a borda da câmera até o fim do mundo
        rep #$20
        .a16
        lda #(WORLD_RIGHT - 48)
        cmp z:DP_TEMP_00
        bcc @SaveSlideRight
        lda z:DP_TEMP_00
        bra @SaveSlideRight

@ClampDeathRight:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 48)        ; Borda direita visível da tela
        cmp z:DP_TEMP_00
        bcc @SaveSlideRight
        lda z:DP_TEMP_00
@SaveSlideRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        bra @DoneSlide

@SlideLeft:
        eor #$FF
        clc
        adc #1
        rep #$20
        .a16
        and #$00FF
        sta z:DP_TEMP_00

        sep #$20
        .a8
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        beq @ClampDeathLeft             ; Se estiver morrendo, trava na borda visível da tela!

        ; Vivo (super knockback intermediário): pode atravessar a borda da câmera até 0
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcs @SaveSlideLeft
        lda #0
        bra @SaveSlideLeft

@ClampDeathLeft:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcc @UseCamLeft
        cmp Camera_X                    ; Borda esquerda visível da tela
        bcs @SaveSlideLeft
@UseCamLeft:
        lda Camera_X
@SaveSlideLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8


@DoneSlide:
        lda #1                          ; Garante Z=0 (ainda em hitstun)
        sec                             ; Carry Set = consumiu o frame em hitstun
        rts

@NotHurt:
        clc                             ; Carry Clear = livre para executar IA
        rts
.endproc



.proc UpdateRestingState
        lda #STATE_RESTING
        sta a:MeleeCrabStruct::State, y
        rts
.endproc

.proc UpdatePreSpawnState
        ; 1. Pisca o olho na rachadura a cada 12 frames
        lda FrameCounter
        and #$3F
        bne @CheckTrigger
        lda a:MeleeCrabStruct::Anim_Frame, y
        eor #$01
        sta a:MeleeCrabStruct::Anim_Frame, y

@CheckTrigger:
        ; 2. Espera o Spawn_Delay acabar (ou se for 0, pula quando o herói chegar perto!)
        lda a:MeleeCrabStruct::Spawn_Delay, y
        beq @CheckProximity
        sec
        sbc #1
        sta a:MeleeCrabStruct::Spawn_Delay, y
        rts

@CheckProximity:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc BigHero + BigHeroStruct::X_Pos
        bcs @AbsDist
        EOR #$FFFF
        clc
        adc #1
@AbsDist:
        cmp #96                         ; Pula quando o herói estiver a 96 pixels!
        sep #$20
        .a8
        bcs @Wait

        ; --- INICIA O PULO MICHAEL JACKSON! ---
        lda #STATE_SPAWNING
        sta a:MeleeCrabStruct::State, y
        lda a:MeleeCrabStruct::Y_Pos, y
        sta a:MeleeCrabStruct::Base_Ground_Y, y ; Salva o chão exato
        lda #<(-6)                      ; Impulso inicial para cima (-6 px/frame)
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y
        lda #0
        sta a:MeleeCrabStruct::Anim_Frame, y

        ; Olha na direção do herói antes de saltar
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        bcc @FaceRight
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        rts
@FaceRight:
        lda #1
        sta a:MeleeCrabStruct::Facing, y
@Wait:
        rts
.endproc

;-------------------------------------------------------------------------------
;   SUB-ROTINA: ClampEnemyY
;   Entrada: Y = Ponteiro da struct MeleeCrabStruct
;-------------------------------------------------------------------------------
.proc ClampEnemyY


@CheckGroundTop:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_TOP_Y
        bcs @CheckBottomY
        lda #STREET_TOP_Y
        sta a:MeleeCrabStruct::Y_Pos, y
        rts


@CheckBottomY:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_BOTTOM_Y
        bcc @Done
        lda #STREET_BOTTOM_Y
        sta a:MeleeCrabStruct::Y_Pos, y

@Done:
        rts
.endproc



.proc UpdateSpawningState
        ; Decrementa HurtTimer durante a queda (se tiver tomado pedrada no ar)
        jsr UpdateEnemyHurtAndKnockback

        ; 1. Aplica velocidade vertical ao Y_Pos
        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc a:MeleeCrabStruct::Spawn_Vel_Y, y
        sta a:MeleeCrabStruct::Y_Pos, y

        ; 2. Gravidade suave (a cada 2 frames aumenta +1 na velocidade)
        lda FrameCounter
        and #$01
        bne @CheckLanding
        lda a:MeleeCrabStruct::Spawn_Vel_Y, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Spawn_Vel_Y, y

        ; Troca frame de animação no ápice do pulo (quando começa a cair)
        lda a:MeleeCrabStruct::Spawn_Vel_Y, y
        bmi @CheckLanding
        lda #1
        sta a:MeleeCrabStruct::Anim_Frame, y

@CheckLanding:
        ; 3. Verifica se voltou para o chão original (Base_Ground_Y)
        lda a:MeleeCrabStruct::Spawn_Vel_Y, y
        bmi @StillInAir                 ; Se ainda está subindo (< 0), não pousou

        lda a:MeleeCrabStruct::Y_Pos, y
        cmp a:MeleeCrabStruct::Base_Ground_Y, y
        bcc @StillInAir

        ; --- POUSOU NO CHÃO! ---
        lda a:MeleeCrabStruct::Base_Ground_Y, y
        sta a:MeleeCrabStruct::Y_Pos, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        lda #0
        STA a:MeleeCrabStruct::Anim_Frame, y
        LDA #WALK_ANIM_SPEED                    
        sta a:MeleeCrabStruct::Anim_Timer, y
@StillInAir:
        rts
.endproc

.proc UpdateDyingState
        ; --- APLICA O ARREMESSO CURTO DURANTE A MORTE (exceto caixas) ---
        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_CRATE
        beq @AnimacaoMorte
        jsr UpdateEnemyHurtAndKnockback

@AnimacaoMorte:
        lda a:MeleeCrabStruct::Dying_Timer, y
        inc a
        sta a:MeleeCrabStruct::Dying_Timer, y
        cmp #DYING_DURATION_FRAMES
        bcc @CheckStages

        ; Acabou o tempo de morte -> Transiciona para DEAD definitivo
        lda #STATE_DEAD
        sta a:MeleeCrabStruct::State, y
        lda #1
        sta HUD_Dirty_Flag
        rts

@CheckStages:
        ; Frames 0..15  -> Frame 0 (Explosão no ar)
        ; Frames 16..31 -> Frame 1 (1º impacto no chão)
        ; Frames 32..45 -> Frame 2 (2º quique / bounce menor)
        ; Frames 46..71 -> Frame 3 (Repouso espalhado no chão)
        cmp #20
        bcc @SetFrame0
        cmp #24
        bcc @SetFrame1
        cmp #28
        bcc @SetFrame2

        lda #3
        sta a:MeleeCrabStruct::Dying_Anim_Frame, y
        rts

@SetFrame0:
        lda #0
        sta a:MeleeCrabStruct::Dying_Anim_Frame, y
        rts
@SetFrame1:
        lda #1
        sta a:MeleeCrabStruct::Dying_Anim_Frame, y
        rts
@SetFrame2:
        lda #2
        sta a:MeleeCrabStruct::Dying_Anim_Frame, y
        rts
.endproc


.proc UpdateWalkAnimation
        lda a:MeleeCrabStruct::Anim_Timer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::Anim_Timer, y
        bne @Done 
        
        lda #WALK_ANIM_SPEED 
        sta a:MeleeCrabStruct::Anim_Timer, y
        
        ;TODO perguntar pra IA o que ta acontecendo aqui.
        lda a:MeleeCrabStruct::Anim_Frame, y 
        eor #$01 
        sta a:MeleeCrabStruct::Anim_Frame, y
@Done:
        rts
.endproc


; Define a hurtbox do inimigo MeleeCrab com base na posição atual
.proc UpdateMeleeCrabGeometry
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sta a:MeleeCrabStruct::Hurtbox_X1, y
        clc
        adc #48
        sta a:MeleeCrabStruct::Hurtbox_X2, y
        sep #$20
        .a8

        lda a:MeleeCrabStruct::Y_Pos, y
        sta a:MeleeCrabStruct::Hurtbox_Y1, y
        clc
        adc #64
        sta a:MeleeCrabStruct::Hurtbox_Y2, y
        rts
.endproc


.proc UpdatePreparingState
        ; Vira na direção do herói enquanto prepara o golpe
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8
        bcc @FaceRightPrep
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @UpdateTimerPrep
@FaceRightPrep:
        lda #1
        sta a:MeleeCrabStruct::Facing, y

@UpdateTimerPrep:
        lda a:MeleeCrabStruct::Preparing_Timer, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Preparing_Timer, y
        cmp #PREPARING_DURATION_FRAMES
        bne @Anim
 
        lda #STATE_ATACKING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y 
        sta a:MeleeCrabStruct::Attacking_Timer, y
        
        lda #ATTACKING_ANIM_SPEED
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, y
        rts

@Anim:
        lda a:MeleeCrabStruct::Preparing_Anim_Timer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        bne @Done 

        lda #PREPARING_ANIM_SPEED 
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        
        lda a:MeleeCrabStruct::Preparing_Anim_Frame, y
        clc
        adc #1                          
        cmp #PREPARING_MAX_FRAMES          
        bcc @SaveFramePrep                  
        lda #0                          
@SaveFramePrep:
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
@Done:
        rts
.endproc


.proc UpdateAttackingState
        lda a:MeleeCrabStruct::Attacking_Timer, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Attacking_Timer, y
        cmp #ATTACKING_DURATION_FRAMES
        bne @Anim

        ; Fim do Golpe: Sanitização Atômica e Chamada de preparing
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y  
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, y
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y

        lda #STATE_WALKING              
        sta a:MeleeCrabStruct::State, y
        rts

@Anim:
        lda a:MeleeCrabStruct::Attacking_Anim_Timer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, y
        bne @Done

        lda #ATTACKING_ANIM_SPEED 
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, y
        
        lda a:MeleeCrabStruct::Attacking_Anim_Frame, y
        clc
        adc #1                          
        cmp #ATTACK_MAX_FRAMES          
        bcc @SaveFrame                  
        lda #0                          
@SaveFrame:
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y

        CMP #1
        beq @AtivarHitbox
        
        lda #0
        sta a:MeleeCrabStruct::Hitbox_Active, y
        bra @Done

@AtivarHitbox:
        lda #1
        sta a:MeleeCrabStruct::Hitbox_Active, y

        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #16                             
        sta a:MeleeCrabStruct::Hitbox_Y1, y
        clc
        adc #ENEMY_HURTBOX_HEIGHT                             
        sta a:MeleeCrabStruct::Hitbox_Y2, y

        lda a:MeleeCrabStruct::Facing, y
        bne @HitboxDireitaAtaque                  

@HitboxEsquerdaAtaque:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc #ENEMY_HURTBOX_WIDTH
        bcs @SaveHitLeft
        lda #0
@SaveHitLeft:
        sta a:MeleeCrabStruct::Hitbox_X1, y
        lda a:MeleeCrabStruct::X_Pos, y 
        sta a:MeleeCrabStruct::Hitbox_X2, y
        sep #$20
        .a8
        bra @Done

@HitboxDireitaAtaque:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #64                             
        sta a:MeleeCrabStruct::Hitbox_X1, y
        clc
        adc #ENEMY_HURTBOX_WIDTH                             
        sta a:MeleeCrabStruct::Hitbox_X2, y
        sep #$20
        .a8
@Done:
        rts
.endproc

;-------------------------------------------------------------------------------
;   ApplyEnemyMovement - INTELIGÊNCIA DE FILTRO E EVASÃO DE CORPO
;-------------------------------------------------------------------------------
.proc ApplyEnemyMovement
        sep #$20
        .a8
        sty z:DP_ENEMY_STRUCT_PTR

        ; 1. Verifica se há necessidade de contornar o corpo do herói ao cruzá-lo
        jsr HandleBodyEvasion
        bcc @FisicaPadrao               ; Carry Clear = caminho livre, segue física normal
        rts                             ; Carry Set = evadiu neste frame, encerra

@FisicaPadrao:
        ; 2. Executa aproximação suave (1px/frame) e lógica de ataque
        jsr HandleNormalPhysics
        rts
.endproc

; =============================================================================
; HandleBodyEvasion
; Só contorna verticalmente se o inimigo precisar CRUZAR o herói para chegar
; ao Target_Attack_X e estiver na mesma faixa horizontal/vertical.
; Saída: Carry Set = moveu neste frame | Carry Clear = livre para física normal
; =============================================================================
.proc HandleBodyEvasion
        sep #$20
        .a8

        ; 1. Verifica se o inimigo precisa cruzar o herói em X:
        ;    Se (Inimigo_Centro_X < Hero_Centro_X) e (Target_X < Hero_X), estão do mesmo lado!
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24
        sta z:DP_TEMP_00                ; DP_TEMP_00 = Centro X do inimigo

        cmp z:DP_HERO_CENTER_X
        bcs @EnemyOnRightOfHero

@EnemyOnLeftOfHero:
        ; Inimigo está à esquerda do herói: só cruza se Target_Attack_X > Hero.X_Pos
        lda BigHero + BigHeroStruct::X_Pos
        cmp a:MeleeCrabStruct::Target_Attack_X, y
        bcc @CheckOverlapBox            ; Hero.X_Pos < Target_Attack_X -> precisa cruzar!
        jmp @SemBloqueio16              ; Alvo também está à esquerda -> não precisa cruzar!

@EnemyOnRightOfHero:
        ; Inimigo está à direita do herói: só cruza se Target_Attack_X < Hero.X_Pos
        lda a:MeleeCrabStruct::Target_Attack_X, y
        cmp BigHero + BigHeroStruct::X_Pos
        bcc @CheckOverlapBox            ; Target_Attack_X < Hero.X_Pos -> precisa cruzar!
        jmp @SemBloqueio16              ; Alvo também está à direita -> não precisa cruzar!

@CheckOverlapBox:
        ; 2. Verifica proximidade horizontal (|Centro_Inimigo - Centro_Heroi| < 34px)
        lda z:DP_TEMP_00
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @AbsDistX
        eor #$FFFF
        inc a
@AbsDistX:
        cmp #34
        bcs @SemBloqueio16

        ; 3. Verifica proximidade vertical (|Inimigo.Y - Hero.Y| < 22px - com histerese)
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        bpl @AbsDistY
        eor #$FF
        inc a
@AbsDistY:
        cmp #22
        bcs @SemBloqueio                 ; Já abriu 22px de folga vertical -> pode cruzar em X livremente!

        ; 4. Contorna verticalmente 1px/frame em direção ao centro da rua (Y = 128)
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #128
        bcs @ContornarParaCima

@ContornarParaBaixo:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        bra @AplicaMovimentoX

@ContornarParaCima:
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y

@AplicaMovimentoX:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_X, y
        bcc @EvasaoDireita

@EvasaoEsquerda:
        lda a:MeleeCrabStruct::X_Pos, y
        cmp Camera_X
        beq @ClampEvasaoLeft
        bcc @ClampEvasaoLeft
        sec
        sbc #1
        bra @SaveEvasaoLeft
@ClampEvasaoLeft:
        lda Camera_X
@SaveEvasaoLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        sec
        rts

@EvasaoDireita:
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 48)
        sta z:DP_TEMP_00

        lda a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_00
        bcs @ClampEvasaoRight
        clc
        adc #1
        bra @SaveEvasaoRight
@ClampEvasaoRight:
        lda z:DP_TEMP_00
@SaveEvasaoRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        sec
        rts

@SemBloqueio16:
        sep #$20
        .a8
@SemBloqueio:
        clc
        rts
.endproc

; =============================================================================
; HandleNormalPhysics - Movimentação 1px/frame em 16-bit relativo à Camera_X
; =============================================================================
.proc HandleNormalPhysics
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc a:MeleeCrabStruct::Target_Attack_X, y
        bpl @CalcAbsX
        eor #$FFFF
        inc a

@CalcAbsX:
        cmp #ENEMY_ATTACK_DISTANCE
        sep #$20
        .a8
        bcs @ContinuaAndar
        jmp @PertoNoX

@ContinuaAndar:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_X, y
        bcc @IrParaDireita
        jmp @IrParaEsquerda

@IrParaDireita:
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 48)
        sta z:DP_TEMP_00                ; Limite direito visível da câmera

        lda a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_00
        bcs @ClampRight

        clc
        adc #1
        sta a:MeleeCrabStruct::X_Pos, y
        bra @SetFacingRight

@ClampRight:
        lda z:DP_TEMP_00
        sta a:MeleeCrabStruct::X_Pos, y

@SetFacingRight:
        sep #$20
        .a8
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        bra @AjustarY

@IrParaEsquerda:
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp Camera_X
        beq @ClampLeft
        bcc @ClampLeft

        sec
        sbc #1
        sta a:MeleeCrabStruct::X_Pos, y
        bra @SetFacingLeft

@ClampLeft:
        lda Camera_X
        sta a:MeleeCrabStruct::X_Pos, y

@SetFacingLeft:
        sep #$20
        .a8
        lda #0
        sta a:MeleeCrabStruct::Facing, y

@AjustarY:
        sep #$20
        .a8

        ; Proteção anti-oscilação: se ainda estiver cruzando o corpo do herói em X (< 34px),
        ; não puxa o Y de volta para a linha do herói até terminar de atravessar!
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @CheckCrossSafeX
        eor #$FFFF
        inc a
@CheckCrossSafeX:
        cmp #34
        sep #$20
        .a8
        bcc @FimMovimento               ; Ainda cruzando o herói: mantém a folga vertical!

        lda a:MeleeCrabStruct::Y_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_Y, y
        beq @FimMovimento
        bcc @DescerY

@SubirY:
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@DescerY:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@PertoNoX:
        ; Garante que o inimigo olhe para o herói enquanto ajusta o Y
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24
        cmp z:DP_HERO_CENTER_X
        sep #$20
        .a8
        bcc @FaceRightPertoX
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @CheckAlignY
@FaceRightPertoX:
        lda #1
        sta a:MeleeCrabStruct::Facing, y

@CheckAlignY:
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc a:MeleeCrabStruct::Target_Attack_Y, y
        bpl @CalcAbsY
        eor #$FF
        inc a

@CalcAbsY:
        cmp #ENEMY_ATTACK_Y_RANGE
        bcc @AtaqueConsolidado

@ApenasReposicionaY:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp a:MeleeCrabStruct::Target_Attack_Y, y
        bcc @DescerY2
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@DescerY2:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@AtaqueConsolidado:
        sep #$20
        .a8
        lda a:MeleeCrabStruct::Attack_Sector, y
        cmp #2
        bcs @ManterPosicaoEspera

        ; Papéis 0 e 1: Estão na linha de frente, preparam o ataque
        lda #STATE_PREPARING
        sta a:MeleeCrabStruct::State, y
        rts

@ManterPosicaoEspera:
        rts

@FimMovimento:
        rts
.endproc


.proc DrawMeleeCrab
        ; Recupera o índice do inimigo na pilha
        rep #$20
        .a16
        lda 3,s
        TAY
        sty z:DP_ENEMY_STRUCT_PTR
        sep #$20
        .a8
        .i16

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne CheckHurtTimer
        rts

CheckHurtTimer:
        ; Pisca nos últimos 12 frames da morte (Dying_Timer >= 60) antes de sumir
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bne @CheckHitStunFlicker
        lda a:MeleeCrabStruct::Dying_Timer, y
        cmp #60
        bcc @IniciaDesenho
        and #%00000001
        beq @AbortaDesenho
        bra @IniciaDesenho

@CheckHitStunFlicker:
        lda a:MeleeCrabStruct::HurtTimer, y
        beq @IniciaDesenho

        and #%00000001
        beq @AbortaDesenho


@IniciaDesenho:
        ; 1. Calcula Screen_X = World_X - Camera_X em 16-bit
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc Camera_X
        sta z:DP_ENEMY_DRAW_X                ; DP_TEMP_07 ($32-$33) = Screen_X assinado (-2048..+2048)

        ; 2. Culling Horizontal: Só desenha se -64 <= Screen_X < 256
        clc
        adc #64                         ; Desloca [-64..255] para [0..319]
        cmp #(256 + 64)                 ; Se >= 320, está totalmente fora da tela!
        sep #$20
        .a8
        bcs @AbortaDesenho

        ; 3. Guarda Y_Pos (descontando altura de salto se for RapaNuiCrab pulando), Facing e frame
        lda a:MeleeCrabStruct::Y_Pos, y
        sta z:DP_ENEMY_DRAW_Y

        lda a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_RAPA
        bne @StoreFacing
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @StoreFacing
        lda z:DP_ENEMY_DRAW_Y
        sec
        sbc a:MeleeCrabStruct::Spawn_Vel_Y, y
        STA z:DP_ENEMY_DRAW_Y

@StoreFacing:

        lda a:MeleeCrabStruct::Facing, y
        sta z:DP_TEMP_03

        jsr ResolveAnimationFrame
        sta z:DP_TEMP_00                ; Índice do frame (agora seguro pois Screen_X está em DP_TEMP_07)
        jsr GetAnimationTablePointer

        lda #$00
        sta z:DP_MELEE_CRAB_STRUCT_PTR+2
        sta z:DP_MELEE_CRAB_LAYOUT_PTR+2

        ldy #0
        lda z:DP_TEMP_00
        clc
        adc z:DP_MELEE_CRAB_STRUCT_PTR
        sta z:DP_TEMP_CALC
        lda z:DP_MELEE_CRAB_STRUCT_PTR+1
        adc #0
        sta z:DP_TEMP_CALC+1
        lda #$00
        sta z:DP_TEMP_CALC+2

        lda [DP_TEMP_CALC], y
        sta z:DP_MELEE_CRAB_LAYOUT_PTR
        iny
        lda [DP_TEMP_CALC], y
        sta z:DP_MELEE_CRAB_LAYOUT_PTR+1

        JSR RenderMeleeCrabSprites
@AbortaDesenho:
        rts
.endproc


.proc ResolveAnimationFrame
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        beq @CheckDyingFrame            ; Prioridade máxima: se está morrendo, mostra sprite de morte!

        lda a:MeleeCrabStruct::HurtTimer, y
        beq @CheckStates
        lda #4                          ; Frame de Hurt normal (quando ainda está vivo)
        rts
@CheckStates:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_PRE_SPAWN
        bne @CheckSpawning
        lda a:MeleeCrabStruct::Anim_Frame, y
        bne @PreSpawn1
        lda #24                         ; Índice 12 (* 2 = 24): PreSpawn0
        rts
@PreSpawn1:
        lda #26                         ; Índice 13 (* 2 = 26): PreSpawn1
        rts

@CheckSpawning:
        cmp #STATE_SPAWNING
        bne @CheckDyingFrame
        lda a:MeleeCrabStruct::Anim_Frame, y
        bne @Spawn1
        lda #28                         ; Índice 14 (* 2 = 28): Spawning0
        rts
@Spawn1:
        lda #30                         ; Índice 15 (* 2 = 30): Spawning1
        rts
        
@CheckDyingFrame:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        bne @CheckResting

        lda a:MeleeCrabStruct::Dying_Anim_Frame, y
        beq @Dying0
        cmp #1
        beq @Dying1
        cmp #2
        beq @Dying2
@Dying3:
        lda #22                         ; Índice 11 (* 2 = 22): Dying3 (Repouso no chão)
        rts
@Dying0:
        lda #16                         ; Índice 8 (* 2 = 16): Dying0 (Explosão no ar)
        rts
@Dying1:
        lda #18                         ; Índice 9 (* 2 = 18): Dying1 (1º impacto no chão)
        rts
@Dying2:
        lda #20                         ; Índice 10 (* 2 = 20): Dying2 (2º quique / bounce)
        rts

@CheckResting:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_RESTING              
        beq @Walk0
        cmp #STATE_PREPARING
        bne @CheckAttacking
        lda a:MeleeCrabStruct::Preparing_Anim_Frame, y
        cmp #1
        beq @Prep1
        cmp #2
        beq @Prep2
@Prep0: lda #6
        rts
@Prep1: lda #8
        rts
@Prep2: lda #10
        rts
@CheckAttacking:
        cmp #STATE_ATACKING
        bne @CheckWalking
        lda a:MeleeCrabStruct::Attacking_Anim_Frame, y
        bne @Attack1
@Attack0: lda #12
        rts
@Attack1: lda #14
        rts
@CheckWalking:
        lda a:MeleeCrabStruct::Anim_Frame, y
        bne @Walk1
@Walk0: lda #0
        rts
@Walk1: lda #2
        rts
.endproc

.proc GetAnimationTablePointer
        LDA a:MeleeCrabStruct::Enemy_Type, y
        cmp #ENEMY_TYPE_DENGUE
        beq @ChaveiaDengue
        cmp #ENEMY_TYPE_DENGUE_FLYING
        beq @ChaveiaDengueFlying
        cmp #ENEMY_TYPE_VADER
        BEQ @ChaveiaVader
        CMP #ENEMY_TYPE_RAPA
        BEQ @ChaveiaRapa
        CMP #ENEMY_TYPE_PENNY
        BEQ @ChaveiaPenny
        CMP #ENEMY_TYPE_CRATE
        BEQ @ChaveiaCrate

        
@ChaveiaCrate:
     LDY #.loword(Crate_Animation_Table)
     sty z:DP_MELEE_CRAB_STRUCT_PTR
     RTS

@ChaveiaVader:
        ldy #.loword(Vader_Animation_Table)
        sty z:DP_MELEE_CRAB_STRUCT_PTR
        rts
@ChaveiaDengue:
        ldy #.loword(Dengue_Animation_Table)
        sty z:DP_MELEE_CRAB_STRUCT_PTR
        RTS
@ChaveiaDengueFlying:
        ldy #.loword(DengueFlying_Animation_Table)
        sty z:DP_MELEE_CRAB_STRUCT_PTR
        RTS
@ChaveiaRapa:
        LDY #.loword(Rapa_Animation_Table)
        sty z:DP_MELEE_CRAB_STRUCT_PTR
        RTS
@ChaveiaPenny:
        LDY #.loword(Penny_Animation_Table)
        sty z:DP_MELEE_CRAB_STRUCT_PTR
        RTS
.endproc



.proc RenderMeleeCrabSprites
    ldy #$0000

@DrawLoop:
    iny
    iny                             ; Aponta para o byte 2 (Tile ID)
    lda [DP_MELEE_CRAB_LAYOUT_PTR], y
    cmp #EMPTY_TILE                 ; Se for $FF, pula
    beq @SkipEmptyTile

    sta z:DP_TEMP_08                ; Guarda o Tile ID final
    dey
    dey                             ; Volta Y para o byte 0 (Offset X)
    jsr WriteSingleCrabOAM          ; Processa coordenadas e grava os 4 bytes na OAM
    bra @CheckLoopEnd

@SkipEmptyTile:
    iny
    iny                             ; Avança Y do byte 2 para o byte 4 (próximo tile)

@CheckLoopEnd:
    cpy #64
    bne @DrawLoop
    rts
.endproc



; Entrada: Y = byte 0 do tile atual na matriz | X = índice atual na OAMMIRROR
; Saída:   Y avançado em +4 | X avançado em +4 | Acumulador garantido em 8-bit (.a8)
.proc WriteSingleCrabOAM
    lda #$00
    sta z:DP_MELEE_CRAB_LAYOUT_PTR+2

    lda z:DP_TEMP_03
    bne @DrawXNormal

@DrawXInverted:
    lda #48
    sec
    sbc [DP_MELEE_CRAB_LAYOUT_PTR], y
    bra @CalcTileScreenX

@DrawXNormal:
    lda [DP_MELEE_CRAB_LAYOUT_PTR], y

@CalcTileScreenX:
    rep #$20
    .a16
    and #$00FF
    cmp #$0080
    bcc @PosTileOff
    ora #$FF00                      ; Extensão de sinal para offset negativo

@PosTileOff:
    clc
    adc z:DP_ENEMY_DRAW_X
    cmp #256
    bcs @TileOffScreen

    ; --- TILE VISÍVEL (0..255) ---
    sep #$20
    .a8
    sta OAMMIRROR, x                ; Byte 0: Screen_X
    inx
    iny
    lda [DP_MELEE_CRAB_LAYOUT_PTR], y
    clc
    adc z:DP_ENEMY_DRAW_Y
    sta OAMMIRROR, x                ; Byte 1: Screen_Y
    inx
    iny
    bra @DrawTileID

@TileOffScreen:
    sep #$20
    .a8
    sta OAMMIRROR, x                ; Byte 0: Screen_X (baixo)
    inx
    iny
    lda #$F0                        ; Esconde verticalmente fora da tela
    sta OAMMIRROR, x                ; Byte 1: Screen_Y
    inx
    iny

@DrawTileID:
    lda z:DP_TEMP_08                ; Byte 2: Grava o Tile ID resolvido
    sta OAMMIRROR, x
    inx
    iny

    lda [DP_MELEE_CRAB_LAYOUT_PTR], y
    sta z:DP_TEMP_00                ; Byte 3: Atributos originais
    lda z:DP_TEMP_03
    bne @NoFlip

    lda z:DP_TEMP_00
    eor #%01000000                  ; Inverte bit de H-Flip
    sta z:DP_TEMP_00

@NoFlip:
    lda z:DP_TEMP_00
    sta OAMMIRROR, x
    inx
    iny
    rts
.endproc


.segment "RODATA"

; =============================================================================
; MATRIZES COMPARTILHADAS ENTRE TODOS OS INIMIGOS (DYING & PRE-SPAWNING)
; =============================================================================
; CommonCrab_Layout_Dying0:
; .byte 0,  0,EMPTY_TILE,$31, 16,  0,$EE,$31, 32,  0,$EE,$31, 48,  0,EMPTY_TILE,$31
; .byte 0, 16,EMPTY_TILE,$31, 16, 16,$EE,$31, 32, 16,$EE,$31, 48, 16,EMPTY_TILE,$31
; .byte 0, 32,$EE,$31,        16, 32,$EE,$31, 32, 32,$EE,$31, 48, 32,$EE,$31
; .byte 0, 48,$EE,$31,        16, 48,$EE,$31, 32, 48,$EE,$31, 48, 48,$EE,$31

; CommonCrab_Layout_Dying1:
; .byte 3,  2,EMPTY_TILE,$31, 14,  2,$EE,$31, 30,  1,$EE,$31, 47,  0,EMPTY_TILE,$31
; .byte 1, 14,EMPTY_TILE,$31, 18, 14,$EE,$31, 34, 18,$EE,$31, 50, 16,EMPTY_TILE,$31
; .byte 2, 30,$EE,$31,        17, 30,$EE,$31, 31, 30,$EE,$31, 49, 32,$EE,$31
; .byte 3, 46,$EE,$31,        15, 47,$EE,$31, 33, 50,$EE,$31, 47, 48,$EE,$31

CommonCrab_Layout_PreSpawning0:
.byte 3,  2,EMPTY_TILE,$31, 14,  2,EMPTY_TILE,$31, 30,  1,EMPTY_TILE,$31, 47,  0,EMPTY_TILE,$31
.byte 1, 14,EMPTY_TILE,$31, 18, 14,EMPTY_TILE,$31, 34, 18,EMPTY_TILE,$31, 50, 16,EMPTY_TILE,$31
.byte 2, 30,EMPTY_TILE,$31, 17, 30,EMPTY_TILE,$31, 31, 30,EMPTY_TILE,$31, 49, 32,EMPTY_TILE,$31
.byte 0, 48,$8C,$31,        16, 48,$00,$71,        32, 48,$8C,$F1,        48, 48,EMPTY_TILE,$71

CommonCrab_Layout_PreSpawning1:
.byte 3,  2,EMPTY_TILE,$31, 14,  2,EMPTY_TILE,$31, 30,  1,EMPTY_TILE,$31, 47,  0,EMPTY_TILE,$31
.byte 1, 14,EMPTY_TILE,$31, 18, 14,EMPTY_TILE,$31, 34, 18,EMPTY_TILE,$31, 50, 16,EMPTY_TILE,$31
.byte 2, 30,EMPTY_TILE,$31, 17, 30,EMPTY_TILE,$31, 31, 30,EMPTY_TILE,$31, 49, 32,EMPTY_TILE,$31
.byte 0, 48,$8C,$31,        16, 48,$00,$31,        32, 48,$8C,$F1,        48, 48,EMPTY_TILE,$71


; =============================================================================
; BANCO DE MATRIZES DE ANIMAÇÃO DO VADERCRAB
; =============================================================================
VaderCrab_Layout:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$02,$31, 32,  0,$04,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$40,$31,        16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,        16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

VaderCrab_Layout_Frame1:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$02,$31, 32,  0,$04,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$46,$71,        16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71,        16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

VaderCrab_Layout_Hurt:
.byte 0, 10,EMPTY_TILE,$31, 16, 10,$02,$31, 32, 10,$04,$31, 48, 10,EMPTY_TILE,$31
.byte 0, 22,EMPTY_TILE, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 22,EMPTY_TILE, $31
.byte 0, 32,$46,$71,        16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71,        16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

VaderCrab_Layout_FramePreparing0:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$02,$31, 32,  0,$04,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$48,$31,        16, 32,$4A,$31, 32, 32,$4C,$31, 48, 32,$4E,$31
.byte 0, 48,$C0,$31,        16, 48,$C2,$31, 32, 48,$C4,$31, 48, 48,$C6,$31

VaderCrab_Layout_FramePreparing1:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$02,$31, 32,  0,$04,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$A0,$31,        16, 32,$A2,$31, 32, 32,$A4,$31, 48, 32,$A6,$31
.byte 0, 48,$C0,$31,        16, 48,$C2,$31, 32, 48,$C4,$31, 48, 48,$C6,$31

VaderCrab_Layout_FramePreparing2:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$02,$31, 32,  0,$04,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,$80,$31,        16, 16,$22,$31, 32, 16,$24,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$A0,$31,        16, 32,$A2,$31, 32, 32,$A4,$31, 48, 32,$A6,$31
.byte 0, 48,$C0,$31,        16, 48,$C2,$31, 32, 48,$C4,$31, 48, 48,$C6,$31

VaderCrab_Layout_FrameAttacking0:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$0A,$31, 32,  0,$0C,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,$80,$31,        16, 16,$2A,$31, 32, 16,$2C,$31, 48, 16,EMPTY_TILE, $31
.byte 0, 32,$A0,$31,        16, 32,$A2,$31, 32, 32,$A4,$31, 48, 32,$A6,$31
.byte 0, 48,$C0,$31,        16, 48,$C2,$31, 32, 48,$C4,$31, 48, 48,$C6,$31

VaderCrab_Layout_FrameAttacking1:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$0A,$31, 32,  0,$0C,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE, $71, 16, 16,$2A,$31, 32, 16,$2C,$31, 48, 16,$8E,$31
.byte 0, 32,$A8,$31,        16, 32,$AA,$31, 32, 32,$AC,$31, 48, 32,$AE,$31
.byte 0, 48,$C8,$31,        16, 48,$CA,$31, 32, 48,$CC,$31, 48, 48,$CE,$31

VaderCrab_Layout_Spawning0:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$0A,$31, 32,  0,$0C,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,$80,$31,        16, 16,$2A,$31, 32, 16,$2C,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$A0,$31,        16, 32,$A2,$31, 32, 32,$A4,$31, 48, 32,$A6,$31
.byte 0, 48,$C0,$31,        16, 48,$C2,$31, 32, 48,$C4,$31, 48, 48,$C6,$31

VaderCrab_Layout_Spawning1:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$0A,$31, 32,  0,$0C,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE,$31, 16, 16,$2A,$31, 32, 16,$2C,$31, 48, 16,$8E,$31
.byte 0, 32,$A8,$31,        16, 32,$AA,$31, 32, 32,$AC,$31, 48, 32,$AE,$31
.byte 0, 48,$C8,$31,        16, 48,$CA,$31, 32, 48,$CC,$31, 48, 48,$CE,$31


; --- VADERCRAB (Cabeça $02/$04/$22/$24 + Pinças $40/$60) ---
VaderCrab_Layout_Dying0:
.byte <(-6), 14,EMPTY_TILE,$31,  10, <(-6),$02,$31, 36, <(-8),$04,$31, 48, 10,EMPTY_TILE,$31
.byte <(-8), 26,$40,$31,         12, 12,$22,$31,    34, 14,$24,$31,    54, 24,$40,$71
.byte <(-12), 40,$60,$31,        14, 34,$42,$31,    34, 34,$42,$71,    58, 38,$60,$71
.byte <(-4), 48,$62,$31,         18, 46,$64,$31,    32, 46,$64,$71,    50, 48,$62,$71

VaderCrab_Layout_Dying1:
.byte 0,  0,EMPTY_TILE,$31,       6, 49,$02,$B1,    38, 50,$04,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-14), 50,$40,$71,        16, 51,$22,$31,    32, 51,$24,$31,    60, 49,$40,$31
.byte <(-18), 52,$60,$31,        12, 52,$42,$71,    36, 52,$42,$31,    64, 51,$60,$71
.byte <(-6), 52,$62,$31,         22, 50,$64,$71,    28, 50,$64,$31,    52, 52,$62,$71

VaderCrab_Layout_Dying2:
.byte 0,  0,EMPTY_TILE,$31,       3, 39,$02,$31,    41, 40,$04,$31,    48,  0,EMPTY_TILE,$31
.byte <(-17), 41,$40,$F1,        15, 42,$22,$B1,    34, 42,$24,$B1,    64, 40,$40,$B1
.byte <(-21), 43,$60,$F1,        10, 43,$42,$31,    39, 43,$42,$71,    68, 42,$60,$B1
.byte <(-8), 43,$62,$F1,         21, 41,$64,$31,    30, 41,$64,$71,    55, 43,$62,$B1

VaderCrab_Layout_Dying3:
.byte 0,  0,EMPTY_TILE,$31,       1, 51,$02,$B1,    44, 52,$04,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-20), 52,$40,$71,        14, 53,$22,$31,    36, 53,$24,$31,    67, 51,$40,$31
.byte <(-24), 54,$60,$71,         8, 54,$42,$71,    42, 54,$42,$31,    71, 53,$60,$31
.byte <(-10), 54,$62,$71,        20, 52,$64,$71,    32, 52,$64,$31,    58, 54,$62,$31


; =============================================================================
; BANCO DE MATRIZES DE ANIMAÇÃO DO DengueCRAB
; =============================================================================
DengueCrab_Layout:
.byte 30, 18,$EA,$31,          46, 18,$EC,$31, 16,  0,$06,$31, 30,  0,$08,$31
.byte 0, 16,EMPTY_TILE,$71,     16, 16,$26,$31, 32, 16,$28,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_Frame1:
.byte 30, 18,$EA,$31,          46, 18,$EC,$31, 16,  0,$06,$31, 30,  0,$08,$31
.byte 0, 16,EMPTY_TILE,$71,     16, 16,$26,$31, 32, 16,$28,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$46,$71,           16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71,           16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

DengueCrab_Layout_Hurt:
.byte 30, 26,$EA,$31,          46, 26,$EC,$31, 16,  8,$06,$31, 30,  8,$08,$31
.byte 0, 24,EMPTY_TILE,$71,     16, 24,$26,$31, 32, 24,$28,$31, 48, 24,EMPTY_TILE,$31
.byte 0, 32,$46,$71,           16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71,           16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

DengueCrab_Layout_FramePreparing0:
.byte 27, 18,$EA,$31,          43, 18,$EC,$31, 13,  0,$06,$31, 27,  0,$08,$31
.byte <(-3), 16,EMPTY_TILE,$71, 13, 16,$26,$31, 29, 16,$28,$31, 45, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_FramePreparing1:
.byte 30, 18,$EA,$31,          46, 18,$EC,$31, 16,  0,$06,$31, 30,  0,$08,$31
.byte 0, 16,EMPTY_TILE,$71,     16, 16,$26,$31, 32, 16,$28,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_FramePreparing2:
.byte 24, 18,$EA,$31,          40, 18,$EC,$31, 10,  0,$06,$31, 24,  0,$08,$31
.byte <(-6), 16,EMPTY_TILE,$71, 10, 16,$26,$31, 26, 16,$28,$31, 42, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_FrameAttacking0:
.byte 33, 18,$EA,$31,          49, 18,$EC,$31, 19,  0,$06,$31, 33,  0,$08,$31
.byte 3, 16,EMPTY_TILE,$71,     19, 16,$26,$31, 35, 16,$28,$31, 51, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_FrameAttacking1:
.byte 36, 18,$EA,$31,          52, 18,$EC,$31, 19,  0,$06,$31, 33,  0,$08,$31
.byte 3, 16,EMPTY_TILE,$71,     19, 16,$26,$31, 35, 16,$28,$31, 51, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_Spawning0:
.byte 33, 18,$EA,$31,          49, 18,$EC,$31, 19,  0,$06,$31, 33,  0,$08,$31
.byte 3, 16,EMPTY_TILE,$31,    19, 16,$26,$31, 35, 16,$28,$31, 51, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

DengueCrab_Layout_Spawning1:
.byte 36, 18,$EA,$31,          52, 18,$EC,$31, 19,  0,$06,$31, 33,  0,$08,$31
.byte 3, 16,EMPTY_TILE,$31,    19, 16,$26,$31, 35, 16,$28,$31, 51, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,           16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,           16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

; --- DENGUECRAB (Cabeça $06/$08/$26/$28 + Pedra/Arma $EA/$EC) ---
DengueCrab_Layout_Dying0:
.byte 38,  4,$EA,$31,            54,  6,$EC,$31,    10, <(-6),$06,$31, 36, <(-8),$08,$31
.byte <(-8), 26,$40,$31,         12, 12,$26,$31,    34, 14,$28,$31,    54, 24,$40,$71
.byte <(-12), 40,$60,$31,        14, 34,$42,$31,    34, 34,$42,$71,    58, 38,$60,$71
.byte <(-4), 48,$62,$31,         18, 46,$64,$31,    32, 46,$64,$71,    50, 48,$62,$71

DengueCrab_Layout_Dying1:
.byte 42, 48,$EA,$71,            58, 50,$EC,$71,     6, 49,$06,$B1,    38, 50,$08,$B1
.byte <(-14), 50,$40,$71,        16, 51,$26,$31,    32, 51,$28,$31,    60, 49,$40,$31
.byte <(-18), 52,$60,$31,        12, 52,$42,$71,    36, 52,$42,$31,    64, 51,$60,$71
.byte <(-6), 52,$62,$31,         22, 50,$64,$71,    28, 50,$64,$31,    52, 52,$62,$71

DengueCrab_Layout_Dying2:
.byte 45, 38,$EA,$B1,            62, 40,$EC,$B1,     3, 39,$06,$31,    41, 40,$08,$31
.byte <(-17), 41,$40,$F1,        15, 42,$26,$B1,    34, 42,$28,$B1,    64, 40,$40,$B1
.byte <(-21), 43,$60,$F1,        10, 43,$42,$31,    39, 43,$42,$71,    68, 42,$60,$B1
.byte <(-8), 43,$62,$F1,         21, 41,$64,$31,    30, 41,$64,$71,    55, 43,$62,$B1

DengueCrab_Layout_Dying3:
.byte 48, 50,$EA,$71,            66, 52,$EC,$71,     1, 51,$06,$B1,    44, 52,$08,$B1
.byte <(-20), 52,$40,$71,        14, 53,$26,$31,    36, 53,$28,$31,    67, 51,$40,$31
.byte <(-24), 54,$60,$71,         8, 54,$42,$71,    42, 54,$42,$31,    71, 53,$60,$31
.byte <(-10), 54,$62,$71,        20, 52,$64,$71,    32, 52,$64,$31,    58, 54,$62,$31



; =============================================================================
; MATRIZES DO DengueFlying SEM O OBJETO ($EA/$EC) NA MÃO DURANTE O VOO
; =============================================================================
DengueFlying_Layout_EmptyHand0:
.byte 30, 18,EMPTY_TILE,$31,  46, 18,EMPTY_TILE,$31, 16,  0,$06,$31, 30,  0,$08,$31
.byte 0, 16,EMPTY_TILE,$71,   16, 16,$26,$31,        32, 16,$28,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$40,$31,         16, 32,$42,$31,        32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31,         16, 48,$62,$31,        32, 48,$62,$71, 48, 48,$60,$71

DengueFlying_Layout_EmptyHand1:
.byte 30, 18,EMPTY_TILE,$31,  46, 18,EMPTY_TILE,$31, 16,  0,$06,$31, 30,  0,$08,$31
.byte 0, 16,EMPTY_TILE,$71,   16, 16,$26,$31,        32, 16,$28,$31, 48, 16,EMPTY_TILE,$31
.byte 0, 32,$46,$71,         16, 32,$44,$71,        32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71,         16, 48,$64,$71,        32, 48,$64,$31, 48, 48,$66,$31



; =============================================================================
; BANCO DE MATRIZES DE ANIMAÇÃO DO RapaCRAB
; =============================================================================
RapaNuiCrab_Layout:
.byte 0,  0,$FF,$31, 16,  0,$E2,$31, 32,  0,$E4,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$E6,$31, 32, 16,$E8,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_Frame1:
.byte 0,  0,$FF,$31, 16,  0,$E2,$31, 32,  0,$E4,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$E6,$31, 32, 16,$E8,$31, 48, 16,$FF,$31
.byte 0, 32,$46,$71, 16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71, 16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

RapaNuiCrab_Layout_Hurt:
.byte 0,  0,$FF,$31, 16,  8,$E2,$31, 32,  8,$E4,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$E6,$31, 32, 16,$E8,$31, 48, 16,$FF,$31
.byte 0, 32,$46,$71, 16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71, 16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31
RapaNuiCrab_Layout_FramePreparing0:
.byte 0,  3,$FF,$31, 16, 3,$E2,$31, 32,  3,$E4,$31, 48,  3,$FF,$31
.byte 0, 19,$FF,$31, 16, 19,$E6,$31, 32, 19,$E8,$31, 48, 19,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_FramePreparing1:
.byte 0, 6,$FF,$31, 16,  6,$E2,$31, 32,  6,$E4,$31, 48,  6,$FF,$31
.byte 0, 22,$FF,$31, 16, 22,$E6,$31, 32, 22,$E8,$31, 48, 22,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_FramePreparing2:
.byte 0,  8,$FF,$31, 16,  8,$E2,$31, 32,  8,$E4,$31, 48,  8,$FF,$31
.byte 0, 24,$FF,$31, 16, 24,$E6,$31, 32, 24,$E8,$31, 48, 24,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_FrameAttacking0:
.byte 0,  0,$FF,$31, 16,  0,$86,$31, 32,  0,$88,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$82,$31, 32, 16,$84,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_FrameAttacking1:
.byte 0,  0,$FF,$31, 16,  0,$86,$31, 32,  0,$88,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$82,$31, 32, 16,$84,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_Spawning0:
.byte 0,  0,$FF,$31, 16,  0,$86,$31, 32,  0,$88,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$82,$31, 32, 16,$84,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

RapaNuiCrab_Layout_Spawning1:
.byte 0,  0,$FF,$31, 16,  0,$86,$31, 32,  0,$88,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$82,$31, 32, 16,$84,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71


; --- RAPANUICRAB (Cabeça Moai $E2/$E4/$E6/$E8) ---
RapaNuiCrab_Layout_Dying0:
.byte 0,  0,EMPTY_TILE,$31,      10, <(-6),$E2,$31, 36, <(-8),$E4,$31, 48,  0,EMPTY_TILE,$31
.byte <(-8), 26,$40,$31,         12, 12,$E6,$31,    34, 14,$E8,$31,    54, 24,$40,$71
.byte <(-12), 40,$60,$31,        14, 34,$42,$31,    34, 34,$42,$71,    58, 38,$60,$71
.byte <(-4), 48,$62,$31,         18, 46,$64,$31,    32, 46,$64,$71,    50, 48,$62,$71

RapaNuiCrab_Layout_Dying1:
.byte 0,  0,EMPTY_TILE,$31,       6, 49,$E2,$B1,    38, 50,$E4,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-14), 50,$40,$71,        16, 51,$E6,$31,    32, 51,$E8,$31,    60, 49,$40,$31
.byte <(-18), 52,$60,$31,        12, 52,$42,$71,    36, 52,$42,$31,    64, 51,$60,$71
.byte <(-6), 52,$62,$31,         22, 50,$64,$71,    28, 50,$64,$31,    52, 52,$62,$71

RapaNuiCrab_Layout_Dying2:
.byte 0,  0,EMPTY_TILE,$31,       3, 39,$E2,$31,    41, 40,$E4,$31,    48,  0,EMPTY_TILE,$31
.byte <(-17), 41,$40,$F1,        15, 42,$E6,$B1,    34, 42,$E8,$B1,    64, 40,$40,$B1
.byte <(-21), 43,$60,$F1,        10, 43,$42,$31,    39, 43,$42,$71,    68, 42,$60,$B1
.byte <(-8), 43,$62,$F1,         21, 41,$64,$31,    30, 41,$64,$71,    55, 43,$62,$B1

RapaNuiCrab_Layout_Dying3:
.byte 0,  0,EMPTY_TILE,$31,       1, 51,$E2,$B1,    44, 52,$E4,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-20), 52,$40,$71,        14, 53,$E6,$31,    36, 53,$E8,$31,    67, 51,$40,$31
.byte <(-24), 54,$60,$71,         8, 54,$42,$71,    42, 54,$42,$31,    71, 53,$60,$31
.byte <(-10), 54,$62,$71,        20, 52,$64,$71,    32, 52,$64,$31,    58, 54,$62,$31

; =============================================================================
; BANCO DE MATRIZES EXCLUSIVAS DO PennyCRAB (CABEÇA $48/$4A/$68/$6A + BALÃO)
; =============================================================================
PennyCrab_Layout:
.byte 0,  0,$FF,$31, 16,  0,$48,$31, 32,  0,$4A,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$68,$31, 32, 16,$6A,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

PennyCrab_Layout_Frame1:
.byte 0,  0,$FF,$31, 16,  0,$48,$31, 32,  0,$4A,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$68,$31, 32, 16,$6A,$31, 48, 16,$FF,$31
.byte 0, 32,$46,$71, 16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71, 16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

PennyCrab_Layout_Hurt:
.byte 0,  0,$FF,$31, 16,  8,$48,$31, 32,  8,$4A,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$68,$31, 32, 16,$6A,$31, 48, 16,$FF,$31
.byte 0, 32,$46,$71, 16, 32,$44,$71, 32, 32,$44,$31, 48, 32,$46,$31
.byte 0, 48,$66,$71, 16, 48,$64,$71, 32, 48,$64,$31, 48, 48,$66,$31

PennyCrab_Layout_FramePreparing0:
.byte 46, 18,BALLOON_TILE_SMALL,BALLOON_ATTR_TOP_HVFLIP,   16,  0,$48,$31, 32,  0,$4A,$31, 50, 18,BALLOON_TILE_BIG,BALLOON_ATTR_TOP_HVFLIP
.byte 46, 22,BALLOON_TILE_SMALL,BALLOON_ATTR_BOT_HFLIP,    16, 16,$68,$31, 32, 16,$6A,$31, 50, 22,BALLOON_TILE_BIG,BALLOON_ATTR_BOT_HFLIP
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

PennyCrab_Layout_FramePreparing1:
.byte 45, 15,BALLOON_TILE_SMALL,BALLOON_ATTR_TOP_HVFLIP,   16,  0,$48,$31, 32,  0,$4A,$31, 55, 15,BALLOON_TILE_BIG,BALLOON_ATTR_TOP_HVFLIP
.byte 45, 25,BALLOON_TILE_SMALL,BALLOON_ATTR_BOT_HFLIP,    16, 16,$68,$31, 32, 16,$6A,$31, 55, 25,BALLOON_TILE_BIG,BALLOON_ATTR_BOT_HFLIP
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71

PennyCrab_Layout_FramePreparing2:
.byte 44, 12,BALLOON_TILE_SMALL,BALLOON_ATTR_TOP_HVFLIP,   16,  0,$48,$31, 32,  0,$4A,$31, 60, 12,BALLOON_TILE_BIG,BALLOON_ATTR_TOP_HVFLIP
.byte 44, 28,BALLOON_TILE_SMALL,BALLOON_ATTR_BOT_HFLIP,    16, 16,$68,$31, 32, 16,$6A,$31, 60, 28,BALLOON_TILE_BIG,BALLOON_ATTR_BOT_HFLIP
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71


PennyCrab_Layout_FrameAttacking0:
.byte 0,  0,$FF,$31, 16,  0,$48,$31, 32,  0,$4A,$31, 48,  0,$FF,$31
.byte 0, 16,$FF,$31, 16, 16,$68,$31, 32, 16,$6A,$31, 48, 16,$FF,$31
.byte 0, 32,$40,$31, 16, 32,$42,$31, 32, 32,$42,$71, 48, 32,$40,$71
.byte 0, 48,$60,$31, 16, 48,$62,$31, 32, 48,$62,$71, 48, 48,$60,$71


; --- PENNYCRAB (Cabeça Palhaço $48/$4A/$68/$6A) ---
PennyCrab_Layout_Dying0:
.byte 0,  0,EMPTY_TILE,$31,      10, <(-6),$48,$31, 36, <(-8),$4A,$31, 48,  0,EMPTY_TILE,$31
.byte <(-8), 26,$40,$31,         12, 12,$68,$31,    34, 14,$6A,$31,    54, 24,$40,$71
.byte <(-12), 40,$60,$31,        14, 34,$42,$31,    34, 34,$42,$71,    58, 38,$60,$71
.byte <(-4), 48,$62,$31,         18, 46,$64,$31,    32, 46,$64,$71,    50, 48,$62,$71

PennyCrab_Layout_Dying1:
.byte 0,  0,EMPTY_TILE,$31,       6, 49,$48,$B1,    38, 50,$4A,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-14), 50,$40,$71,        16, 51,$68,$31,    32, 51,$6A,$31,    60, 49,$40,$31
.byte <(-18), 52,$60,$31,        12, 52,$42,$71,    36, 52,$42,$31,    64, 51,$60,$71
.byte <(-6), 52,$62,$31,         22, 50,$64,$71,    28, 50,$64,$31,    52, 52,$62,$71

PennyCrab_Layout_Dying2:
.byte 0,  0,EMPTY_TILE,$31,       3, 39,$48,$31,    41, 40,$4A,$31,    48,  0,EMPTY_TILE,$31
.byte <(-17), 41,$40,$F1,        15, 42,$68,$B1,    34, 42,$6A,$B1,    64, 40,$40,$B1
.byte <(-21), 43,$60,$F1,        10, 43,$42,$31,    39, 43,$42,$71,    68, 42,$60,$B1
.byte <(-8), 43,$62,$F1,         21, 41,$64,$31,    30, 41,$64,$71,    55, 43,$62,$B1

PennyCrab_Layout_Dying3:
.byte 0,  0,EMPTY_TILE,$31,       1, 51,$48,$B1,    44, 52,$4A,$B1,    48,  0,EMPTY_TILE,$31
.byte <(-20), 52,$40,$71,        14, 53,$68,$31,    36, 53,$6A,$31,    67, 51,$40,$31
.byte <(-24), 54,$60,$71,         8, 54,$42,$71,    42, 54,$42,$31,    71, 53,$60,$31
.byte <(-10), 54,$62,$71,        20, 52,$64,$71,    32, 52,$64,$31,    58, 54,$62,$31

; =============================================================================
; BANCO DE MATRIZES DA PIRÂMIDE DE CAIXAS (4-3-2-1, 16x16 com overlap de 3px)
; Base Y = 48 (48 + 16 = 64px, encostada exata no chão do Y-Sorting!)
; =============================================================================
Crate_Layout_Idle:
; Linha 1 (Base - 4 caixas: X = 0, 13, 26, 39 | Y = 48)
.byte  0, 48,$80,$31,  13, 48,$80,$31,  26, 48,$80,$31,  39, 48,$80,$31
; Linha 2 (3 caixas: X = 6, 19, 32 | Y = 35)
.byte  6, 35,$80,$31,  19, 35,$80,$31,  32, 35,$80,$31,   0,  0,EMPTY_TILE,$31
; Linha 3 (2 caixas: X = 13, 26 | Y = 22)
.byte 13, 22,$80,$31,  26, 22,$80,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31
; Linha 4 (Topo - 1 caixa: X = 19 | Y = 9)
.byte 19,  9,$80,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31

; Frame 1 da morte LEGO: peças saltando e abrindo para os lados
Crate_Layout_Dying0:
.byte <(-10), 42,$80,$31,   8, 38,$80,$31,  31, 36,$80,$31,  49, 40,$80,$31
.byte  <(-4), 24,$80,$31,  18, 20,$80,$31,  40, 25,$80,$31,   0,  0,EMPTY_TILE,$31
.byte      6, 10,$80,$31,  33,  8,$80,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31
.byte     20, <(-4),$80,$31, 0, 0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31

; Frame 2 da morte LEGO: peças espalhadas caindo no chão (Y = 48..52)
Crate_Layout_Dying1:
.byte <(-18), 50,$80,$31,   4, 48,$80,$71,  36, 51,$80,$31,  56, 49,$80,$71
.byte <(-12), 46,$80,$71,  16, 49,$80,$31,  46, 47,$80,$71,   0,  0,EMPTY_TILE,$31
.byte      0, 51,$80,$31,  39, 50,$80,$71,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31
.byte     22, 48,$80,$71,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31

Crate_Layout_Dying2:
.byte <(-19), 41,$80,$B1,  2, 39,$80,$F1,  38, 42,$80,$B1,  59, 40,$80,$F1
.byte <(-13), 37,$80,$F1, 15, 38,$80,$B1,  48, 36,$80,$F1,   0,  0,EMPTY_TILE,$31
.byte   <(-2), 40,$80,$B1, 41, 39,$80,$F1,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31
.byte     24, 37,$80,$F1,  0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31

Crate_Layout_Dying3:
.byte <(-22), 51,$80,$71,  0, 50,$80,$31,  41, 52,$80,$71,  63, 50,$80,$31
.byte <(-15), 49,$80,$31, 14, 51,$80,$71,  51, 49,$80,$31,   0,  0,EMPTY_TILE,$31
.byte   <(-4), 52,$80,$71, 44, 51,$80,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31
.byte     26, 50,$80,$31,  0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31,   0,  0,EMPTY_TILE,$31


Crate_Animation_Table:
.word .loword(Crate_Layout_Idle)        ; Walk0
.word .loword(Crate_Layout_Idle)        ; Walk1
.word .loword(Crate_Layout_Idle)        ; Hurt
.word .loword(Crate_Layout_Idle)        ; Prep0
.word .loword(Crate_Layout_Idle)        ; Prep1
.word .loword(Crate_Layout_Idle)        ; Prep2
.word .loword(Crate_Layout_Idle)        ; Atk0
.word .loword(Crate_Layout_Idle)        ; Atk1
.word .loword(Crate_Layout_Dying0)      ; Dying0 (Peças LEGO voando!)
.word .loword(Crate_Layout_Dying1)      ; Dying1 (Peças LEGO caindo no chão!)
.word .loword(Crate_Layout_Dying2)   
.word .loword(Crate_Layout_Dying3) 
.word .loword(Crate_Layout_Idle)        ; PreSpawn0
.word .loword(Crate_Layout_Idle)        ; PreSpawn1
.word .loword(Crate_Layout_Idle)        ; Spawning0
.word .loword(Crate_Layout_Idle)        ; Spawning1


;; --- Tabelas de Animação de 16-bit ---
Vader_Animation_Table:
.word .loword(VaderCrab_Layout)
.word .loword(VaderCrab_Layout_Frame1)
.word .loword(VaderCrab_Layout_Hurt)
.word .loword(VaderCrab_Layout_FramePreparing0)
.word .loword(VaderCrab_Layout_FramePreparing1)
.word .loword(VaderCrab_Layout_FramePreparing2)
.word .loword(VaderCrab_Layout_FrameAttacking0)
.word .loword(VaderCrab_Layout_FrameAttacking1)
.word .loword(VaderCrab_Layout_Dying0)
.word .loword(VaderCrab_Layout_Dying1)
.word .loword(VaderCrab_Layout_Dying2)   
.word .loword(VaderCrab_Layout_Dying3) 
.word .loword(CommonCrab_Layout_PreSpawning0)
.word .loword(CommonCrab_Layout_PreSpawning1)
.word .loword(VaderCrab_Layout_Spawning0)
.word .loword(VaderCrab_Layout_Spawning1)

Dengue_Animation_Table:
.word .loword(DengueCrab_Layout)
.word .loword(DengueCrab_Layout_Frame1)
.word .loword(DengueCrab_Layout_Hurt)
.word .loword(DengueCrab_Layout_FramePreparing0)
.word .loword(DengueCrab_Layout_FramePreparing1)
.word .loword(DengueCrab_Layout_FramePreparing2)
.word .loword(DengueCrab_Layout_FrameAttacking0)
.word .loword(DengueCrab_Layout_FrameAttacking1)
.word .loword(DengueCrab_Layout_Dying0)
.word .loword(DengueCrab_Layout_Dying1)
.word .loword(DengueCrab_Layout_Dying2)   
.word .loword(DengueCrab_Layout_Dying3) 
.word .loword(CommonCrab_Layout_PreSpawning0)
.word .loword(CommonCrab_Layout_PreSpawning1)
.word .loword(DengueCrab_Layout_Spawning0)
.word .loword(DengueCrab_Layout_Spawning1)

Rapa_Animation_Table:
.word .loword(RapaNuiCrab_Layout)
.word .loword(RapaNuiCrab_Layout_Frame1)
.word .loword(RapaNuiCrab_Layout_Hurt)
.word .loword(RapaNuiCrab_Layout_FramePreparing0)
.word .loword(RapaNuiCrab_Layout_FramePreparing1)
.word .loword(RapaNuiCrab_Layout_FramePreparing2)
.word .loword(RapaNuiCrab_Layout_FrameAttacking0)
.word .loword(RapaNuiCrab_Layout_FrameAttacking1)
.word .loword(RapaNuiCrab_Layout_Dying0)
.word .loword(RapaNuiCrab_Layout_Dying1)
.word .loword(RapaNuiCrab_Layout_Dying2)   
.word .loword(RapaNuiCrab_Layout_Dying3) 
.word .loword(CommonCrab_Layout_PreSpawning0)
.word .loword(CommonCrab_Layout_PreSpawning1)
.word .loword(RapaNuiCrab_Layout_Spawning0)
.word .loword(RapaNuiCrab_Layout_Spawning1)

Penny_Animation_Table:
.word .loword(PennyCrab_Layout)
.word .loword(PennyCrab_Layout_Frame1)
.word .loword(PennyCrab_Layout_Hurt)
.word .loword(PennyCrab_Layout_FramePreparing0)
.word .loword(PennyCrab_Layout_FramePreparing1)
.word .loword(PennyCrab_Layout_FramePreparing2)
.word .loword(PennyCrab_Layout_FrameAttacking0)
.word .loword(PennyCrab_Layout_FrameAttacking0)
.word .loword(PennyCrab_Layout_Dying0)
.word .loword(PennyCrab_Layout_Dying1)
.word .loword(PennyCrab_Layout_Dying2)   
.word .loword(PennyCrab_Layout_Dying3) 
.word .loword(CommonCrab_Layout_PreSpawning0)
.word .loword(CommonCrab_Layout_PreSpawning1)
.word .loword(PennyCrab_Layout)
.word .loword(PennyCrab_Layout_Frame1)



DengueFlying_Animation_Table:
.word .loword(DengueCrab_Layout)           ; Walk0: voando ARMADO
.word .loword(DengueCrab_Layout_Frame1)           ; Walk1: voando ARMADO
.word .loword(DengueCrab_Layout_Hurt)
.word .loword(DengueCrab_Layout_FramePreparing0)  ; Preparing0: mirando ARMADO
.word .loword(DengueCrab_Layout_FramePreparing1)  ; Preparing1: mirando ARMADO
.word .loword(DengueCrab_Layout_FramePreparing2)  ; Preparing2: mirando ARMADO
.word .loword(DengueFlying_Layout_EmptyHand0)     ; Attacking0: 20 frames de MÃOS VAZIAS!
.word .loword(DengueFlying_Layout_EmptyHand1)     ; Attacking1: 20 frames de MÃOS VAZIAS!
.word .loword(DengueCrab_Layout_Dying0)
.word .loword(DengueCrab_Layout_Dying1)
.word .loword(DengueCrab_Layout_Dying2)   
.word .loword(DengueCrab_Layout_Dying3) 
.word .loword(CommonCrab_Layout_PreSpawning0)
.word .loword(CommonCrab_Layout_PreSpawning1)
.word .loword(DengueCrab_Layout_Spawning0)
.word .loword(DengueCrab_Layout_Spawning1)
