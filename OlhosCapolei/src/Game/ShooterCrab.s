;--------
;Este arquivo controla apenas a inteligência do atirador (MoveShooterCrab). Ele aproveita as rotinas de PreSpawn, Spawning, Dying, Hurtbox e ClampEnemyY (que podemos exportar do MeleeCrab.s para não duplicar uma única linha de código!).
;======

.export     MoveShooterCrab

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "Util.inc"

; --- Constantes da IA do Atirador (3 Zonas) ---
SHOOTER_SAFE_DIST_MIN   = 96        ; < 96px: Zona de Perigo (foge / troca de lado)
SHOOTER_SAFE_DIST_MAX   = 200       ; > 184px: Zona Longe (aproxima ate entrar na faixa)
SHOOTER_ALIGN_Y_RANGE   = 8         ; Tolerancia vertical para disparar
SHOOTER_SHOOT_COOLDOWN  = 90        ; 1.5 segundos (90 frames) entre um tiro e outro

SHOOTER_PREP_DURATION   = 36        ; 3 frames de inflar x 12 frames cada = 36 frames
SHOOTER_PREP_ANIM_SPEED = 12
SHOOTER_PREP_MAX_FRAMES = 3

SHOOTER_ATK_DURATION    = 20        ; Tempo exibindo pose pos-disparo (balao ja saiu)

.import BigHero
.import FrameCounter
.import Camera_X
.import HUD_Dirty_Flag

; Rotinas compartilhadas do MeleeCrab.s (evita duplicacao de codigo)
.import UpdateDyingState
.import UpdatePreSpawnState
.import UpdateSpawningState
.import UpdateWalkAnimation
.import UpdateMeleeCrabGeometry
.import ClampEnemyY

; Rotina de spawn do projetil (em EnemyBullets.s)
.import SpawnEnemyBalloon

.segment "CODE"
;-------------------------------------------------------------------------------
;   MoveShooterCrab - ORQUESTRADOR DA IA DO ATIRADOR (PENNY CRAB)
;-------------------------------------------------------------------------------
.proc MoveShooterCrab
        rep #$20
        .a16
        lda 3,s
        tay
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @CheckDying
        rts

@CheckDying:
        cmp #STATE_DYING
        bne @CheckPreSpawn
        jsr UpdateDyingState
        rts

@CheckPreSpawn:
        cmp #STATE_PRE_SPAWN
        bne @CheckSpawning
        jsr UpdatePreSpawnState
        rts

@CheckSpawning:
        cmp #STATE_SPAWNING
        bne @CheckHurt
        jsr UpdateSpawningState
        rts

@CheckHurt:
        ; Se tomar dano enquanto infla o balao, interrompe o ataque!
        lda a:MeleeCrabStruct::HurtTimer, y
        beq @ProcessShooterIA

        sec
        sbc #1
        sta a:MeleeCrabStruct::HurtTimer, y
        bne @ApplyKnockback

        lda #0
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        brl @Done

@ApplyKnockback:
        lda a:MeleeCrabStruct::Knockback_Vel_X, y
        beq @DoneHurt
        bmi @KnockLeft

@KnockRight:
        rep #$20
        .a16
        and #$00FF
        clc
        adc a:MeleeCrabStruct::X_Pos, y
        cmp #(WORLD_RIGHT - 48)
        bcc @SaveKnockRight
        lda #(WORLD_RIGHT - 48)
@SaveKnockRight:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        brl @Done

@KnockLeft:
        eor #$FF
        clc
        adc #1
        rep #$20
        .a16
        and #$00FF
        sta z:DP_TEMP_00
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc z:DP_TEMP_00
        bcs @SaveKnockLeft
        lda #0
@SaveKnockLeft:
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
@DoneHurt:
        brl @Done

@ProcessShooterIA:
        ; Decrementa cooldown de tiro (usando Resting_Timer) se > 0
        lda a:MeleeCrabStruct::Resting_Timer, y
        beq @CheckStates
        dec a
        sta a:MeleeCrabStruct::Resting_Timer, y

@CheckStates:
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @CheckPreparing
        jsr UpdateShooterAttacking
        bra @Done

@CheckPreparing:
        cmp #STATE_PREPARING
        bne @CheckWalking
        jsr UpdateShooterPreparing
        bra @Done

@CheckWalking:
        jsr UpdateShooterMovement
        jsr ClampEnemyY

@Done:
        jsr UpdateMeleeCrabGeometry
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateShooterMovement - IA DE 3 ZONAS + TROCA DE LADO QUANDO ENCURRALADO
;-------------------------------------------------------------------------------
.proc UpdateShooterMovement
        ; 1. Sempre olha na direcao do heroi enquanto posiciona
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #24                         ; Centro X do inimigo
        sta z:DP_TEMP_00                ; DP_TEMP_00 = Centro X do Shooter

        cmp z:DP_HERO_CENTER_X
        sep #$20
        .a8
        bcc @FaceRight
        lda #0
        sta a:MeleeCrabStruct::Facing, y
        bra @CalcDistX
@FaceRight:
        lda #1
        sta a:MeleeCrabStruct::Facing, y



@CalcDistX:
        ; 2. Garante que o inimigo esteja dentro da área visível da câmera
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #12
        cmp a:MeleeCrabStruct::X_Pos, y
        bcc @CheckRightCamBound
        jmp @ZonaLonge                  ; Ficou para trás da borda esquerda -> entra na tela!

@CheckRightCamBound:
        lda Camera_X
        clc
        adc #196                        ; 256 - 48 (largura) - 12 (margem) = 196
        cmp a:MeleeCrabStruct::X_Pos, y
        bcs @CheckHeroDist
        jmp @ZonaLonge                  ; Ficou para fora da borda direita -> entra na tela!

@CheckHeroDist:
        ; 3. Calcula distância horizontal absoluta |Shooter_Center_X - Hero_Center_X|
        lda z:DP_TEMP_00
        sec
        sbc z:DP_HERO_CENTER_X
        bpl @AbsX
        eor #$FFFF
        inc a
@AbsX:
        cmp #SHOOTER_SAFE_DIST_MIN
        bcc @ZonaPerigo                 ; < 96px: Muito perto! Foge ou troca de lado

        cmp #SHOOTER_SAFE_DIST_MAX
        bcc @ZonaSegura
        jmp @ZonaLonge                  ; >= 184px: Muito longe! Aproxima

@ZonaSegura:
        ; --- ZONA SEGURA (96px .. 183px): Alinha apenas o Y e atira ---
        sep #$20
        .a8
        jmp @AlinharYParaTiro

; -----------------------------------------------------------------------------
; ZONA DE PERIGO (< 96px): Recua se tiver espaco; se encurralado, troca de lado!
; -----------------------------------------------------------------------------
@ZonaPerigo:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp z:DP_HERO_CENTER_X
        bcs @HeroEstaAEsquerda          ; Shooter esta a direita do heroi -> tenta recuar p/ direita

@HeroEstaADireita:
        rep #$20
        .a16
        ; Shooter esta a esquerda do heroi: verifica se tem espaco para recuar a esquerda
        lda Camera_X
        clc
        adc #16
        cmp a:MeleeCrabStruct::X_Pos, y
        bcs @Encurralado                ; X_Pos <= Camera_X + 16: encostou na borda esquerda!

        ; Tem espaco: recua 1px para a esquerda
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        jsr UpdateWalkAnimation
        jmp @DesalinharY

@HeroEstaAEsquerda:
        
        rep #$20
        .a16
        ; Shooter esta a direita do heroi: verifica se tem espaco para recuar a direita
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 68)
        sta z:DP_TEMP_01
        lda a:MeleeCrabStruct::X_Pos, y
        cmp z:DP_TEMP_01
        bcs @Encurralado                ; X_Pos >= Camera_X + 192: encostou na borda direita!

        ; Tem espaco: recua 1px para a direita
        clc
        adc #2
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        jsr UpdateWalkAnimation
        jmp @DesalinharY

@Encurralado:
        sep #$20
        .a8

        ; Se o heroi esta perto do topo da rua (< STREET_TOP_Y + 20), foge obrigatoriamente para baixo
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #(STREET_TOP_Y + 20)
        bcc @EstaAbaixoOuIgual

        ; Se o heroi esta perto do fundo da rua (>= STREET_BOTTOM_Y - 20), foge obrigatoriamente para cima
        cmp #(STREET_BOTTOM_Y - 20)
        bcs @EstaAcimaDoHeroi

        ; Caso contrario, foge para o lado em que ja esta em relacao ao heroi
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp BigHero + BigHeroStruct::Y_Pos
        bcc @EstaAcimaDoHeroi

@EstaAbaixoOuIgual:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_BOTTOM_Y
        bcc @CheckDistBaixo
        jmp @IdleParado                 ; Ja chegou no fundo da rua -> para!

@CheckDistBaixo:
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        cmp #32
        bcc @Continua
        jmp @IdleParado
        
@Continua:
        jsr UpdateWalkAnimation
        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #2                          ; Foge continuamente para baixo
        cmp #STREET_BOTTOM_Y
        bcc @SaveYBaixo
        lda #STREET_BOTTOM_Y
@SaveYBaixo:
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@EstaAcimaDoHeroi:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_TOP_Y
        beq @PararNoTopo
        bcs @CheckDistCima
@PararNoTopo:
        jmp @IdleParado                 ; Ja chegou no meio-fio (STREET_TOP_Y) -> para!

@CheckDistCima:
        lda BigHero + BigHeroStruct::Y_Pos
        sec
        sbc a:MeleeCrabStruct::Y_Pos, y
        cmp #32
        bcc @Foge
        jmp @IdleParado

@Foge:
        jsr UpdateWalkAnimation
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc #2                          ; Foge continuamente para cima
        cmp #STREET_TOP_Y
        bcs @SaveFogeY                  ; Trava exatamente em STREET_TOP_Y (96)
        lda #STREET_TOP_Y
@SaveFogeY:
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@DesalinharY:
        ; Enquanto recua em X, abre folga vertical para nao colidir de frente com o heroi
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        bpl @AbsFugaY
        eor #$FF
        inc a
@AbsFugaY:
        cmp #26                         ; Ja abriu 26px de folga vertical? Mantem linha!
        bcc @Decide
        jmp @FimMove

@Decide:
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #(STREET_TOP_Y + 20)
        bcc @DesalinharBaixo
        cmp #(STREET_BOTTOM_Y - 20)
        bcs @DesalinharCima

        lda a:MeleeCrabStruct::Y_Pos, y
        cmp BigHero + BigHeroStruct::Y_Pos
        bcc @DesalinharCima

@DesalinharBaixo:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_BOTTOM_Y
        BCC @Cont
        JMP @FimMove
@Cont:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

@DesalinharCima:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp #STREET_TOP_Y
        beq @FimMove
        bcc @FimMove
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts


; -----------------------------------------------------------------------------
; ZONA LONGE (>= 184px): Anda na direcao do heroi ate entrar na tela
; -----------------------------------------------------------------------------
@ZonaLonge:
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        cmp BigHero + BigHeroStruct::X_Pos
        bcc @AproximarDireita

@AproximarEsquerda:
        rep #$20
        .a16
        sec
        sbc #1
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        jsr UpdateWalkAnimation
        bra @AlinharY

@AproximarDireita:
        rep #$20
        .a16
        clc
        adc #1
        sta a:MeleeCrabStruct::X_Pos, y
        sep #$20
        .a8
        jsr UpdateWalkAnimation

@AlinharY:
        lda a:MeleeCrabStruct::Y_Pos, y
        cmp BigHero + BigHeroStruct::Y_Pos
        beq @FimMove
        bcc @DescerY
        dec a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts
@DescerY:
        inc a
        sta a:MeleeCrabStruct::Y_Pos, y
        rts

; -----------------------------------------------------------------------------
; ZONA SEGURA: Alinha o Y com o heroi e dispara o balao!
; -----------------------------------------------------------------------------
@AlinharYParaTiro:
        lda a:MeleeCrabStruct::Y_Pos, y
        sec
        sbc BigHero + BigHeroStruct::Y_Pos
        bpl @CheckToleranciaY
        eor #$FF
        inc a
@CheckToleranciaY:
        cmp #SHOOTER_ALIGN_Y_RANGE
        bcs @AjustarYSemAnimarPassos    ; Ainda nao alinhou o Y, continua ajustando

        ; Y alinhado! Verifica se o cooldown de disparo ja zerou
        lda a:MeleeCrabStruct::Resting_Timer, y
        bne @IdleParado

        ; --- INICIA O PREPARO (INFLAR BALAO) ---
        lda #STATE_PREPARING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        lda #SHOOTER_PREP_ANIM_SPEED
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        rts

@AjustarYSemAnimarPassos:
        jsr UpdateWalkAnimation
        bra @AlinharY

@IdleParado:
        lda #0
        sta a:MeleeCrabStruct::Anim_Frame, y
@FimMove:
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateShooterPreparing - INFLA O BALAO EM 3 ESTAGIOS E DISPARA NO FINAL
;-------------------------------------------------------------------------------
.proc UpdateShooterPreparing
        lda a:MeleeCrabStruct::Preparing_Timer, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Preparing_Timer, y
        cmp #SHOOTER_PREP_DURATION
        bne @AnimInflar

        ; --- TERMINOU DE INFLAR: DISPARA O BALAO! ---
        jsr SpawnEnemyBalloon           ; Cria o projetil voando na frente do Penny

        lda #STATE_ATACKING
        sta a:MeleeCrabStruct::State, y
        lda #0
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Attacking_Anim_Frame, y
        lda #SHOOTER_SHOOT_COOLDOWN
        sta a:MeleeCrabStruct::Resting_Timer, y
        rts

@AnimInflar:
        lda a:MeleeCrabStruct::Preparing_Anim_Timer, y
        sec
        sbc #1
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y
        bne @Done

        lda #SHOOTER_PREP_ANIM_SPEED
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, y

        lda a:MeleeCrabStruct::Preparing_Anim_Frame, y
        clc
        adc #1
        cmp #SHOOTER_PREP_MAX_FRAMES
        bcc @SavePrepFrame
        lda #(SHOOTER_PREP_MAX_FRAMES - 1)  ; Mantem no frame maximo ate disparar
@SavePrepFrame:
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
@Done:
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateShooterAttacking - POSE POS-DISPARO (SEM O BALAO NA MAO)
;-------------------------------------------------------------------------------
.proc UpdateShooterAttacking
        lda a:MeleeCrabStruct::Attacking_Timer, y
        clc
        adc #1
        sta a:MeleeCrabStruct::Attacking_Timer, y
        cmp #SHOOTER_ATK_DURATION
        bne @Done

        lda #0
        sta a:MeleeCrabStruct::Attacking_Timer, y
        sta a:MeleeCrabStruct::Preparing_Timer, y
        sta a:MeleeCrabStruct::Preparing_Anim_Frame, y
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
@Done:
        rts
.endproc