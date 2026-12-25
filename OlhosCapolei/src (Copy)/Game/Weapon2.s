; -----------------------------------------------------------------------------
;   File: Weapon.s
;   Description: Centralized Weapon, Projectile, and Ground Pickup Subsystem
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     ProcessWeaponAttack
.export     UpdateProjectiles
.export     DrawDroppedWeapon
.export     Weapon_Data_Table 
.export     ClearProjectilePool
.export     LoadActiveWeaponToY
.export     ProcessMeleeAttack
.export     ProcessFireAttack
.export     Weapon_Pool
.export     UpdateAllWeapons
.export     DrawAllGroundWeapons

;----- Imports -----------------------------------------------------------------
.import     BigHero
.import     WeaponA, WeaponB, WeaponC, WeaponD, WeaponE
.import     Bullet_Pool
.import     Camera_X
.import     Reserve_Weapon_Ptr
.import     Rave_Mode_Active


;----- Includes ----------------------------------------------------------------
.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.INCLUDE "Registers.inc"
.include "Audio.inc"

;----- Constants ---------------------------------------------------------------
;MAX_PROJECTILES     = 4         
;WEAPON_ROW_SIZE     = 6        
 ;


; =============================================================================
; TABELA DE DEFINIÇÃO DE ARMAS (Injetada diretamente no segmento CODE para segurança)
; Formato: Tile_ID, Atributos, Tipo_Arma ($00=Branca, $01=Projétil), Dano, Alcance/ID_Proj, Balas
; =============================================================================
.segment "RODATA"

Weapon_Pool:
    .word .loword(WeaponA)
    .word .loword(WeaponB)
    .word .loword(WeaponC)
    .word .loword(WeaponD)
    .word .loword(WeaponE)


;Ainda nao eh usado, mas eh uma ideia boa
Weapon_Data_Table:
    .byte $00, $00, $00, $00, $00, $00  ; ID 0: Desarmado
    ; --- Armas Brancas ---
    .byte $2C, $31, $00, $02, $08, $00  ; ID 1: Faca de Combate
    .byte $2E, $33, $00, $04, $16, $00  ; ID 2: Cano de Ferro
    .byte $4C, $35, $00, $05, $20, $00  ; ID 3: Pedaço de Pau
    ; --- Armas de Projétil ---
    .byte $26, $32, $01, $01, $A0, $05  ; ID 4: Pedra de Arremesso
    .byte $46, $34, $01, $03, $A2, $07  ; ID 5: Pistola 9mm
    .byte $A0, $36, $01, $09, $A4, $01  ; ID 6: Bazuca


Weapon_Layout_Wood:
    .byte 0, <(  0), $6A, $30  
    .byte 16, <(-8), $4A, $30
    .byte 32, <(-16), $2A, $30  
    .byte 48, <(-24), $0A, $30

Weapon_Layout_Wood_Picked:
    .byte 0, <(  0), $66, $30  
    .byte 0, <(-16), $46, $30
    .byte 0, <(-32), $26, $30  
    .byte 0, <(-48), $06, $30

Weapon_Layout_Wood_Attack_Frame00:
     .byte 0, <(  0), $6A, $F0  
    .byte <(-16), <(8), $4A, $F0
    .byte <(-32), <(16), $2A, $F0  
    .byte <(-48), <(24), $0A, $F0
    
Weapon_Layout_Wood_Attack_Frame01:
    .byte 0, <(  0), $64, $30  
    .byte 16, <(  0), $44, $30
    .byte 32, <( 0), $24, $30  
    .byte 48, <( 0), $04, $30

Weapon_Layout_Wood_Attack_Frame02:
     .byte 0, <(  -0), $6A, $30  
    .byte 16, <(-8), $4A, $30
    .byte 32, <(-16), $2A, $30  
    .byte 48, <(-24), $0A, $30

Weapon_Layout_Wood_Attack_Frame10:
    .byte 0, <(  0), $68, $30  
    .byte 8, <(-16), $48, $30
    .byte 16, <(-32), $28, $30  
    .byte 24, <(-48), $08, $30
    
Weapon_Layout_Wood_Attack_Frame11:
    .byte 0, <(  0), $6A, $30  
    .byte 16, <(-8), $4A, $30
    .byte 32, <(-16), $2A, $30  
    .byte 48, <(-24), $0A, $30

Weapon_Layout_Wood_Attack_Frame12:
    .byte 0, <(  0), $64, $30  
    .byte 16, <(  0), $44, $30
    .byte 32, <( 0), $24, $30  
    .byte 48, <( 0), $04, $30

Weapon_Layout_Wood_Attack_Frame20:
    .byte  <(-32), <(0), $64, $30  
    .byte <(-16), <(  0), $44, $30
    .byte <(0), <( 0), $24, $30  
    .byte <(16), <( 0), $04, $30
    
Weapon_Layout_Wood_Attack_Frame21:
    .byte 0, <(  0), $64, $30  
    .byte 16, <(  0), $44, $30
    .byte 32, <( 0), $24, $30  
    .byte 48, <( 0), $04, $30

Weapon_Layout_Wood_Attack_Frame22:
    .byte  <(-32), <(0), $64, $30  
    .byte <(-16), <(  0), $44, $30
    .byte <(0), <( 0), $24, $30  
    .byte <(16), <( 0), $04, $30   


    
Weapon_Layout_Fire:
    .byte 0, <( 0), $C0, $30, 16, <(0), $C2, $30
    .byte 0, <(16), $E0, $30, 16, <(16), $E2, $30

Weapon_Layout_Fire_Picked:
    .byte <(-16), <( 11), $C0, $30, 0, <(11), $C2, $30
    .byte <(-16), <(27), $E0, $30, 0, <(27), $E2, $30

Weapon_Layout_Fire_Attack_Frame00:
    .byte 0, <( 0), $C0, $30, 16, <(0), $C2, $30
    .byte 0, <(16), $E0, $30, 16, <(16), $E2, $30

Weapon_Layout_Fire_Attack_Frame01:
    .byte <(-8), <( 0), $C0, $30, 8, <(0), $C2, $30
    .byte <(-8), <(16), $E0, $30, 8, <(16), $E2, $30

Weapon_Layout_Fire_Attack_Frame02:
    .byte 0, <( 0), $C0, $30, 16, <(0), $C2, $30
    .byte 0, <(16), $E0, $30, 16, <(16), $E2, $30

Weapon_Layout_Chain:
    .byte 0, <(  0), $E8, $30  
    .byte 16, <(0), $EA, $30
    .byte 32, <(0), $EA, $30  
    .byte 48, <(0), $EA, $30

Weapon_Layout_Chain_Picked:
    .byte 0, <(  16), $CC, $30  
    .byte 0, <(32), $EC, $30
    .byte <(-16), <(32), $EA, $30  
    .byte <(-32), <(32), $E8, $30

Weapon_Layout_Chain_Attack_Frame00:
    .byte <(-16), <(0), $EA, $30  
    .byte <(-32), <(0), $EC, $F0
    .byte <(-32), <(16), $CC, $30  
    .byte <(-32), <(32), $E8, $30

Weapon_Layout_Chain_Attack_Frame01:
    .byte 0, <(  0), $EA, $30  
    .byte 16, <(0), $EA, $30
    .byte 32, <(0), $EA, $30  
    .byte 48, <(0), $E8, $30

Weapon_Layout_Chain_Attack_Frame02:
    .byte 0, <(  16), $CC, $30  
    .byte 0, <(32), $EC, $70
    .byte <(16), <(32), $EA, $30  
    .byte <(32), <(32), $E8, $30


; =============================================================================
; TABELAS MESTRES PARA ARMAS EM REPOUSO (Melee_Timer == 0)
; =============================================================================
Weapon_Ground_Table:
    .addr $0000, $0000, $0000        ; IDs 0, 1, 2
    .addr Weapon_Layout_Wood         ; ID 3: Madeira no chão
    .addr $0000                      ; ID 4: Pedra
    .addr Weapon_Layout_Fire         ; ID 5: Pistola no chão
    .addr Weapon_Layout_Chain        ; ID 6: corrente no chão

Weapon_Picked_Table:
    .addr $0000, $0000, $0000        ; IDs 0, 1, 2
    .addr Weapon_Layout_Wood_Picked  ; ID 3: Madeira na mão
    .addr $0000                      ; ID 4: Pedra
    .addr Weapon_Layout_Fire_Picked  ; ID 5: Pistola na mão
    .addr Weapon_Layout_Chain_Picked  ; ID 6: corrente na mão

; =============================================================================
; TABELA MESTRE DE ARMAS (Weapon_Anims_Table)
; Indexado diretamente por Weapon_ID (Multiplicado por 2 em tempo de execução)
; =============================================================================
Weapon_Anims_Table:
    .addr $0000                      ; ID 0: Desarmado (Nulo)
    .addr $0000                      ; ID 1: Faca (Expansão)
    .addr $0000                      ; ID 2: Cano (Expansão)
    .addr Weapon_Wood_Anims_Table    ; ID 3: Pedaço de Pau (Madeira)
    .addr $0000                      ; ID 4: Pedra (Single-tile, não usa sub-tabela)
    .addr Weapon_Fire_Anims_Table    ; ID 5: Pistola / Fogo (Exemplo de expansão Multi-tile)
    .addr Weapon_Chain_Anims_Table    ; ID 6: Corrente)



; =============================================================================
; TABELA DE VETORES DE ANIMAÇÃO (PONTEIROS DE 16-BIT PARA CADA FRAME)
; Organizada linearmente: Var0 (Fr0, Fr1, Var2), Var1 (Fr0, Fr1, Fr2), Var2 (Fr0, Fr1, Fr2)
; =============================================================================
; =============================================================================
; TABELAS DE VETORES DE ANIMAÇÃO ESPECÍFICAS POR ARMA (Matrizes Lineares 3x3)
; =============================================================================
Weapon_Wood_Anims_Table:
    ; --- Variação 0 (Jab 1) ---
    .addr Weapon_Layout_Wood_Attack_Frame00
    .addr Weapon_Layout_Wood_Attack_Frame01
    .addr Weapon_Layout_Wood_Attack_Frame02
    ; --- Variação 1 (Jab 2) ---
    .addr Weapon_Layout_Wood_Attack_Frame10
    .addr Weapon_Layout_Wood_Attack_Frame11
    .addr Weapon_Layout_Wood_Attack_Frame12
    ; --- Variação 2 (Finalizador) ---
    .addr Weapon_Layout_Wood_Attack_Frame20
    .addr Weapon_Layout_Wood_Attack_Frame21
    .addr Weapon_Layout_Wood_Attack_Frame22

Weapon_Fire_Anims_Table:
    ; --- Variação 0 ---
    .addr Weapon_Layout_Fire_Attack_Frame00
    .addr Weapon_Layout_Fire_Attack_Frame01
    .addr Weapon_Layout_Fire_Attack_Frame02
    ; --- Variação 1 ---
    .addr Weapon_Layout_Fire_Attack_Frame00
    .addr Weapon_Layout_Fire_Attack_Frame01
    .addr Weapon_Layout_Fire_Attack_Frame02
    ; --- Variação 2 ---
    .addr Weapon_Layout_Fire_Attack_Frame00
    .addr Weapon_Layout_Fire_Attack_Frame01
    .addr Weapon_Layout_Fire_Attack_Frame02


Weapon_Chain_Anims_Table:
    ; --- Variação 0 ---
    .addr Weapon_Layout_Chain_Attack_Frame00
    .addr Weapon_Layout_Chain_Attack_Frame01
    .addr Weapon_Layout_Chain_Attack_Frame02
    ; --- Variação 1 ---
    .addr Weapon_Layout_Chain_Attack_Frame00
    .addr Weapon_Layout_Chain_Attack_Frame01
    .addr Weapon_Layout_Chain_Attack_Frame02
    ; --- Variação 2 ---
    .addr Weapon_Layout_Chain_Attack_Frame00
    .addr Weapon_Layout_Chain_Attack_Frame01
    .addr Weapon_Layout_Chain_Attack_Frame02


.segment "CODE"
.proc ClearProjectilePool
        php
        rep #$10
        .i16

        ldx #0
@Loop:
        CPX #(WEAPON_POOL_COUNT * 2)
        bcs @Done

        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_CONTAINER
        beq @SkipClearSlot
        cmp #WEAPON_STATE_TO_CONTAINER
        BEQ @SkipClearSlot
        
        ; 1. Zera campos 16-bit (.word)
        rep #$20                        
        .a16
        lda #$0000
        sta a:WeaponStruct::X_Pos, y
        sta a:WeaponStruct::Hitbox_X1, y
        sta a:WeaponStruct::Hitbox_X2, y

        ; 2. Zera campos 8-bit (.byte)
        sep #$20
        .a8
        sta a:WeaponStruct::Active, y
        sta a:WeaponStruct::Weapon_ID, y
        sta a:WeaponStruct::Tile_ID, y
        sta a:WeaponStruct::Tile_Size, y
        sta a:WeaponStruct::Y_Pos, y
        sta a:WeaponStruct::Speed_X, y
        sta a:WeaponStruct::Speed_Y, y
        sta a:WeaponStruct::Target_Y, y
        sta a:WeaponStruct::Melee_Timer, y
        sta a:WeaponStruct::Melee_Frame, y
        sta a:WeaponStruct::Anim_Variation, y
        sta a:WeaponStruct::Hitbox_Active, y
        sta a:WeaponStruct::Hitbox_Y1, y
        sta a:WeaponStruct::Hitbox_Y2, y

@SkipClearSlot:
        inx
        inx
        bra @Loop

@Done:
        plp
        rts
.endproc


;-------------------------------------------------------------------------------
;   ProcessWeaponAttack
;   Entrada: Y = Endereço absoluto do slot ativo (WeaponA ou WeaponB)
;-------------------------------------------------------------------------------
.proc ProcessWeaponAttack
        ; Testa o estado usando o slot parametrizado (Y = WeaponStruct)
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @Exit                       

        ; 1. Transiciona para o estado voando (THROWN)
        lda #WEAPON_STATE_THROWN
        sta a:WeaponStruct::Active, y

        ; 2. Calcula a linha de chão do solo
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #48                         
        sta a:WeaponStruct::Target_Y, y

        ; 3. Verifica se D-Pad Cima está pressionado (Arremesso Antiaéreo vs Normal)
        rep #$20
        .a16
        lda JOYHELD1
        and #UP_BUTTON
        sep #$20
        .a8
        bne @ThrowUpwardAntiAir

@ThrowForwardNormal:
        lda #<(-6)
        sta a:WeaponStruct::Speed_Y, y

        lda BigHero + BigHeroStruct::Facing
        bne @SetSpeedLeft
        lda #6
        sta a:WeaponStruct::Speed_X, y
        bra @DoneThrowVel
@SetSpeedLeft:
        lda #<(-6)
        sta a:WeaponStruct::Speed_X, y
        bra @DoneThrowVel

@ThrowUpwardAntiAir:
        lda #<(-14)
        sta a:WeaponStruct::Speed_Y, y

        lda BigHero + BigHeroStruct::Facing
        bne @SetUpSpeedLeft
        lda #1
        sta a:WeaponStruct::Speed_X, y
        bra @DoneThrowVel
@SetUpSpeedLeft:
        lda #<(-1)
        sta a:WeaponStruct::Speed_X, y

@DoneThrowVel:

@Exit:
        rts
.endproc

;-------------------------------------------------------------------------------
;   UpdateProjectiles
;   Entrada: Y = Endereço absoluto do slot a processar
;-------------------------------------------------------------------------------
.proc UpdateProjectiles
       
        LDA a:WeaponStruct::Active, y
        CMP #WEAPON_STATE_THROWN
        bne @CheckToContainer
        jmp StartFisica

@CheckToContainer:
        cmp #WEAPON_STATE_TO_CONTAINER
        beq MoveToContainerFisica
        cmp #WEAPON_STATE_CONTAINER
        beq LockInContainerFisica
        jmp Continue
LockInContainerFisica:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #120                        ; Centro horizontal da caixa (96 + 24)
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8
        lda #32                         ; Centro vertical da caixa (8 + 24)
        sta a:WeaponStruct::Y_Pos, y
        rts

MoveToContainerFisica:
        ; Alinha X suavemente com o centro do contêiner (Camera_X + 120)
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #120
        sta z:DP_TEMP_00

        lda a:WeaponStruct::X_Pos, y
        cmp z:DP_TEMP_00
        beq @MoveUpContainer
        bcc @SlideRightContainer

@SlideLeftContainer:
        sec
        sbc #4
        cmp z:DP_TEMP_00
        bcs @SaveContainerX
        lda z:DP_TEMP_00
        bra @SaveContainerX

@SlideRightContainer:
        clc
        adc #4
        cmp z:DP_TEMP_00
        bcc @SaveContainerX
        lda z:DP_TEMP_00

@SaveContainerX:
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8

@MoveUpContainer:
        sep #$20
        .a8
        lda a:WeaponStruct::Y_Pos, y
        cmp #37
        bcc @ArrivedAtContainer
        sec
        sbc #7
        sta a:WeaponStruct::Y_Pos, y
        rts

@ArrivedAtContainer:
        lda #32
        sta a:WeaponStruct::Y_Pos, y
        lda #WEAPON_STATE_CONTAINER
        sta a:WeaponStruct::Active, y
        lda #00
        sta a:WeaponStruct::Speed_X, y
        sta a:WeaponStruct::Speed_Y, y

        rep #$20
        .a16
        lda Camera_X
        clc
        adc #120
        sta a:WeaponStruct::X_Pos, y
        tya
        sta Reserve_Weapon_Ptr
        sep #$20
        .a8
        rts
Continue:        
        ; 2. Se estiver equipada, verifica o timer de ataque corpo a corpo
        cmp #WEAPON_STATE_EQUIPPED
        beq Continue2
        jmp Exit
Continue2:        
        lda a:WeaponStruct::Melee_Timer, y
        bne Continue3
        jmp Exit                       ; Se for zero, não há porretada ativa
Continue3:
        ; --- PIPELINE DO MOTOR MELEE ---
        lda a:WeaponStruct::Melee_Timer, y
        dec
        sta a:WeaponStruct::Melee_Timer, y
        beq @MeleeFinished

        ; Define o frame baseado exclusivamente na variável Melee_Timer porretada
        lda a:WeaponStruct::Melee_Timer, y
        cmp #11
        bcs @SetFrame0
        cmp #6
        bcs @SetFrame1

@SetFrame2:
        lda #2
        sta a:WeaponStruct::Melee_Frame, y
        lda #$00
        sta a:WeaponStruct::Hitbox_Active, y    ; Desliga hitbox na recuperação
        rts
        
@SetFrame0:
        lda #$00
        sta a:WeaponStruct::Melee_Frame, y      
        sta a:WeaponStruct::Hitbox_Active, y    ; Desliga hitbox na preparação
        rts

@SetFrame1:
        lda #1
        sta a:WeaponStruct::Melee_Frame, y  ; Frame 1 (Janela de Dano)
        
        ; --- LIGA E GERA A HITBOX DA PORRETADA ---
        lda #1
        sta a:WeaponStruct::Hitbox_Active, y

        ; --- LIMITES VERTICAIS (EIXO Y tridimensional) ---
        ; Alinha a área de dano na altura da cintura/mão do herói
        lda BigHero + BigHeroStruct::Y_Pos
        clc
        adc #16                                 ; Margem superior da colisão
        sta a:WeaponStruct::Hitbox_Y1, y
        clc
        adc #32                                 ; Caixa com 32px de altura vertical
        sta a:WeaponStruct::Hitbox_Y2, y

        ; --- LIMITES HORIZONTAIS (EIXO X baseado no Facing) ---
        lda BigHero + BigHeroStruct::Facing
        bne @HitboxEsquerda

@HitboxDireita:
        ; Ataque para a direita: Projeta a caixa à frente do corpo do Herói (32px de largura)
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #24                                 ; Começa perto do fim do corpo
        sta a:WeaponStruct::Hitbox_X1, y
        clc
        adc #32                                 ; Alcance horizontal do ataque (32 pixels)
        sta a:WeaponStruct::Hitbox_X2, y
        sep #$20
        .a8
        rts

@HitboxEsquerda:
        ; Ataque para a esquerda: Projeta a caixa recuada à esquerda do herói
        rep #$20
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        sec
        sbc #24                                 ; Estica o alcance para trás do X_Pos
        bcs @SalvaX1Esquerda
        LDA #$0000                              ; Evita underflow abaixo de 0 no início do mundo
        sep #$20
        .a8
@SalvaX1Esquerda:
        rep #$20
        .a16
        sta a:WeaponStruct::Hitbox_X1, y
        clc
        adc #32                                 ; Encerra colisão rente ao corpo
        sta a:WeaponStruct::Hitbox_X2, y
        sep #$20
        .a8
        rts

@MeleeFinished:
        lda #$00
        sta a:WeaponStruct::Melee_Frame, y
        sta a:WeaponStruct::Hitbox_Active, y    ; Garante hitbox desligada no fim do golpe
Exit:
        RTS
        

        
StartFisica:
        ; 1. Deslocamento Horizontal (estende o sinal de Speed_X para 16-bit)
        lda a:WeaponStruct::Speed_X, y
        sta z:DP_TEMP_00
        bmi @SpeedXNegativa
        stz z:DP_TEMP_00 + 1
        bra @AplicarDeslocamentoX
@SpeedXNegativa:
        lda #$FF
        sta z:DP_TEMP_00 + 1

@AplicarDeslocamentoX:
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        clc
        adc z:DP_TEMP_00
        sta a:WeaponStruct::X_Pos, y

        ; --- CHECAGEM DE COLISÃO LATERAL (Relativa a Camera_X) ---
@CheckWallRight:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 16)
        sta z:DP_TEMP_00                        ; Limite direito visível na câmera

        lda a:WeaponStruct::X_Pos, y
        cmp z:DP_TEMP_00
        bcc @CheckWallLeft               

        lda Camera_X
        clc
        adc #(SCREEN_RIGHT - 17)
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8
        bra @AplicarFisicaRicochete

@CheckWallLeft:
        rep #$20
        .a16
        lda Camera_X
        clc
        adc #(SCREEN_LEFT + 4)
        sta z:DP_TEMP_00                        ; Limite esquerdo visível na câmera

        lda a:WeaponStruct::X_Pos, y
        cmp z:DP_TEMP_00
        bcs @SemRicochete            

        lda Camera_X
        clc
        adc #(SCREEN_LEFT + 5)
        sta a:WeaponStruct::X_Pos, y
        sep #$20
        .a8

@AplicarFisicaRicochete:
        lda a:WeaponStruct::Speed_X, y
        eor #$FF
        clc
        adc #1
        sta a:WeaponStruct::Speed_X, y

        lda #$FC                                ; Impulso para cima (-4)
        sta a:WeaponStruct::Speed_Y, y
        bra @ProcessVertical

@SemRicochete:
        sep #$20
        .a8

@ProcessVertical:
        ; 2. Deslocamento Vertical + Proteção contra underflow no topo da tela (Y = 0)
        lda a:WeaponStruct::Speed_Y, y
        bmi @MovingUpY

        ; Descendo: soma normalmente
        clc
        adc a:WeaponStruct::Y_Pos, y
        sta a:WeaponStruct::Y_Pos, y
        bra @ApplyGravity

@MovingUpY:
        ; Subindo: trava em Y = 0 se ultrapassar o topo da tela
        clc
        adc a:WeaponStruct::Y_Pos, y
        bcs @StoreUpY
        lda #0
@StoreUpY:
        sta a:WeaponStruct::Y_Pos, y

@ApplyGravity:
        ; Gravidade incrementa +1 frame a frame
        lda a:WeaponStruct::Speed_Y, y
        clc
        adc #$01
        sta a:WeaponStruct::Speed_Y, y

        ; 3. Verifica se a arma atingiu ou passou da sua profundidade alvo no chão
        lda a:WeaponStruct::Y_Pos, y
        cmp a:WeaponStruct::Target_Y, y
        bcc @Exit

        ; --- POUSO E REPOUSO NO CHÃO ---
        lda a:WeaponStruct::Target_Y, y
        sta a:WeaponStruct::Y_Pos, y

        lda #WEAPON_STATE_GROUND
        sta a:WeaponStruct::Active, y

        lda #$00
        sta a:WeaponStruct::Speed_X, y
        sta a:WeaponStruct::Speed_Y, y

@Exit:
        rts
.endproc


;-------------------------------------------------------------------------------
;   DrawDroppedWeapon
;   Responsabilidade: Renderizar o item e aplicar H-Flip baseado no herói se equipado
;-------------------------------------------------------------------------------
; =============================================================================
; SUBSISTEMA DE RENDERIZAÇÃO DE ARMAS PARAMETRIZADO VIA REGISTRADOR Y (16-bit)
; =============================================================================

;-------------------------------------------------------------------------------
;   DrawDroppedWeapon (Versão Multi-Tile Estável - 8-bit Safe)
;   Entrada: Y = Endereço absoluto de 16-bit da WeaponStruct (WeaponA, WeaponB ou WeaponC)
;   Saída:   X = Incrementado automaticamente na OAMMIRROR
;-------------------------------------------------------------------------------
.proc DrawDroppedWeapon
        
        LDA a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_INACTIVE
        BNE Draw
        rts

Draw:

        ; --- OCULTA A ARMA EQUIPADA DURANTE A ESTRELA DO HERÓI ---
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @CheckSingleOrMulti

        lda BigHero + BigHeroStruct::State
        cmp #STATE_DODGING
        beq @HideEquippedWeapon

        ; --- NOVO: OCULTA A ARMA EQUIPADA DURANTE O SUPER KNOCKBACK ---
        lda BigHero + BigHeroStruct::SuperKnock_Timer
        beq @CheckSingleOrMulti

@HideEquippedWeapon:
        rts
        
@CheckSingleOrMulti:

        ; --- 1. SELEÇÃO RÁPIDA: SE FOR SINGLE-TILE (1), ENTRA NO FAST PATH ---
        lda a:WeaponStruct::Tile_Size, y
        cmp #1
        bne @ProcessMultiTile

         LDA a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_CONTAINER
        bne @SingleWorldCoords

        lda #120
        sta OAMMIRROR, x
        inx
        lda #16
        sta OAMMIRROR, x
        inx
        lda a:WeaponStruct::Tile_ID, y
        sta OAMMIRROR, x
        inx
        lda #$30
        sta OAMMIRROR, x
        inx
        rts

@SingleWorldCoords:
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        sec
        sbc Camera_X
        sta z:DP_TEMP_00                ; Salva Screen_X (16-bit)

        ; Clipping: descarta se saiu da tela (< 0 ou >= 256)
        and #$FF00
        beq @SingleInScreen
        sep #$20
        .a8
        rts

@SingleInScreen:
        sep #$20
        .a8
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        
        lda a:WeaponStruct::Y_Pos, y
        sta OAMMIRROR, x
        inx
        
        lda a:WeaponStruct::Tile_ID, y   
        clc
        adc a:WeaponStruct::Melee_Frame, y   ; ◄ Usando a variável exclusiva de animação
        sta OAMMIRROR, x
        inx     
        
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        bne @SingleDefaultAttributes

        lda BigHero + BigHeroStruct::Facing
        beq @SingleDefaultAttributes

@SingleApplyFlip:
        lda #$30                         ; Página 1 da VRAM
        eor #$40                         ; Injeta H-Flip via Hardware (Bit 6)
        sta OAMMIRROR, x
        inx
        rts

@SingleDefaultAttributes:
        lda #$30                         ; Atributo padrão, Página 1 da VRAM
        sta OAMMIRROR, x
        inx
        rts

  @ProcessMultiTile:
        sty z:DP_WEAPON_POOL_PTR        ; Salva o ponteiro do slot atual (ex: WeaponC)

        ; --- PROTEÇÃO CRÍTICA CONTRA BOOT FANTASMA ---
        lda a:WeaponStruct::Melee_Timer, y
        bne @CalculateDynamicTable
        jmp @LoadDefaultLayout          ; Se o timer for 0, força o layout estático de chão/mão

@CalculateDynamicTable:
        ; =====================================================================
        ; PIPELINE DATA-DRIVEN: BUSCA INDIRETA BASEADA NO WEAPON_ID
        ; =====================================================================
        phy                             ; Preserva ponteiro da estrutura da arma
        phx                             ; Preserva ponteiro do preenchimento da OAM

        rep #$20                        ; Aberto em 16-bit puro para evitar quebra de banco
        .a16
        
        ldx z:DP_WEAPON_POOL_PTR        ; X mapeia a WeaponStruct na RAM

        ; 1. Buscar a Sub-Tabela correta através do Weapon_ID
        lda a:WeaponStruct::Weapon_ID, x
        and #$00FF                      ; Isola byte baixo limpo
        asl                             ; Multiplica ID por 2 (tamanho de .addr)
        tay                             ; Y = Índice da tabela mestre
        
        lda Weapon_Anims_Table, y       ; Lê o endereço base da animação desta arma específica
        sta z:DP_VADER_LAYOUT_PTR       ; Salva no canal limpo de indicação da Direct Page

        ; 2. Calcular índice interno da sub-tabela: (Anim_Variation * 3) + Melee_Frame
        lda a:WeaponStruct::Anim_Variation, x
        and #$00FF                      
        sta z:DP_TEMP_CALC              ; Rascunho temporário de 16-bit
        asl                             ; Variation * 2
        clc
        adc z:DP_TEMP_CALC              ; (Variation * 2) + Variation = Variation * 3
        sta z:DP_TEMP_CALC              

        lda a:WeaponStruct::Melee_Frame, x
        and #$00FF                      
        clc
        adc z:DP_TEMP_CALC              ; Índice linear final em número de frames
        asl                             ; Multiplica por 2 para casar com o tamanho em bytes (.addr)
        tay                             ; Y = Deslocamento final em bytes dentro da sub-tabela

        ; 3. Resgatar o Frame de Animação Real via Ponteiro Indireto da Direct Page
        lda (DP_VADER_LAYOUT_PTR), y    
        sta z:DP_HERO_LAYOUT_PTR        ; Injeta o frame final calculado no motor de desenho padrão

        ; Restaura os registradores e flags originais com segurança
        sep #$20                        ; Retorna acumulador estável para 8-bit
        .a8
        plx                             ; Recupera X OAM original
        ply                             ; Recupera Y Struct original
        
        jmp @StartLoop                  ; Desvia diretamente para o laço gráfico original

@LoadDefaultLayout:
        ; =====================================================================
        ; CARGA DE LAYOUT ESTÁTICO (MÃO / CHÃO) - ISOLAMENTO DE ÍNDICE DE 16-BIT
        ; =====================================================================
        phx                             ; Preserva ponteiro da OAM global (Main.s)
        phy                             ; Preserva ponteiro da WRAM da arma atual

        ; 1. Abre o Acumulador para 16-bit estritamente para limpar e calcular o Offset
        rep #$20
        .a16
        
        ; Lê o Weapon_ID limpando qualquer resíduo do byte alto
        lda a:WeaponStruct::Weapon_ID, y
        and #$00FF                      ; Força o byte alto a ser estritamente $00
        asl                             ; Multiplica ID por 2 (Tamanho de cada .addr)
        tay                             ; Y de 16 bits agora recebe o índice perfeito ($0000, $0002...)

        ; 2. Retorna o Acumulador para 8-bit para fazer a checagem de estado segura
        sep #$20
        .a8

        ldx z:DP_WEAPON_POOL_PTR        ; Mapeia a WeaponStruct corrente na RAM
        lda a:WeaponStruct::Active, x   ; Lê o estado em 8-bit puro
        cmp #WEAPON_STATE_EQUIPPED
        beq @SelectPickedTable

@SelectGroundTable:
        rep #$20                        ; Abre em 16-bit para carregar o endereço do layout da ROM
        .a16
        lda a:Weapon_Ground_Table, y    ; Busca ponteiro correto (Sem lixo no Y)
        sta z:DP_HERO_LAYOUT_PTR        
        sep #$20                        ; Retorna para 8-bit
        .a8
        bra @RestoreContext

@SelectPickedTable:
        rep #$20                        ; Abre em 16-bit para carregar o endereço do layout da ROM
        .a16
        lda a:Weapon_Picked_Table, y    ; Busca ponteiro correto (Sem lixo no Y)
        sta z:DP_HERO_LAYOUT_PTR        
        sep #$20                        ; Retorna para 8-bit
        .a8

@RestoreContext:
        ply                             ; Restaura o Y original (Ponteiro WRAM da arma)
        plx                             ; Restaura o X original (Ponteiro OAMMIRROR da Main.s)
        
        ldy #$0000                      ; Inicializa o indexador do laço multi-tile

@StartLoop:
        ; (O código do loop multi-tile segue idêntico aqui abaixo)
        ldy #$0000                      ; Inicializa o indexador do laço de blocos

@MultiTileLoop:
        ; --- CÁLCULO DO EIXO X ---
        phx                             
        ldx z:DP_WEAPON_POOL_PTR
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_CONTAINER
        beq @MultiContainerX

        cmp #WEAPON_STATE_EQUIPPED
        bne @MultiNoXFlip

        lda BigHero + BigHeroStruct::Facing
        beq @MultiNoXFlip

@MultiXFlip:
        lda #0
        sec
        sbc (DP_HERO_LAYOUT_PTR), y
        bra @MultiApplyXPos

@MultiNoXFlip:
        lda (DP_HERO_LAYOUT_PTR), y

@MultiApplyXPos:
        rep #$20
        .a16
        and #$00FF
        cmp #$0080
        bcc @PosOffset
        ora #$FF00
@PosOffset:
        ldx z:DP_WEAPON_POOL_PTR
        clc
        adc a:WeaponStruct::X_Pos, x
        sec
        sbc Camera_X
        sta z:DP_TEMP_00

        and #$FF00
        beq @MultiInScreen
        sep #$20
        .a8
        plx
        iny
        iny
        iny
        iny
        cpy #16
        bne @MultiTileLoop
        ldy z:DP_WEAPON_POOL_PTR
        rts

@MultiContainerX:
        lda (DP_HERO_LAYOUT_PTR), y
        clc
        adc #120                        ; Posição fixa na tela (centro da caixa)
        sta z:DP_TEMP_00
        cmp #96                         ; Borda esquerda útil (Col 12 * 8)
        bcc @ClipContainerTileX
        cmp #145                        ; Borda direita útil (160 - 16 + 1)
        bcs @ClipContainerTileX
        bra @WriteMultiOAM

@ClipContainerTileX:
        plx
        iny
        iny
        iny
        iny
        cpy #16
        bne @MultiTileLoop
        ldy z:DP_WEAPON_POOL_PTR
        rts

@MultiInScreen:
        sep #$20
        .a8

@WriteMultiOAM:
        plx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        iny

        ; --- CÁLCULO DO EIXO Y ---
        phx
        lda (DP_HERO_LAYOUT_PTR), y
        sta z:DP_TEMP_01                ; Salva offset Y do bloco
        ldx z:DP_WEAPON_POOL_PTR
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_CONTAINER
        beq @MultiContainerY

        lda z:DP_TEMP_01
        clc
        adc a:WeaponStruct::Y_Pos, x
        sta z:DP_TEMP_01
        bra @CommitMultiY

@MultiContainerY:
        lda z:DP_TEMP_01
        clc
        adc #16                         ; Posição fixa na tela (centro da caixa)
        sta z:DP_TEMP_01
        cmp #8                          ; Borda superior útil (Linha 1 * 8)
        bcc @ClipContainerTileY
        cmp #25                         ; Borda inferior útil (72 - 16 + 1)
        bcs @ClipContainerTileY

@CommitMultiY:
        plx
        lda z:DP_TEMP_01
        sta OAMMIRROR, x
        inx
        iny
        bra @ProcessMultiTileID

@ClipContainerTileY:
        plx
        dex                             ; Desfaz o byte X já escrito na OAMMIRROR
        iny                             ; Pula Y, Tile e Attr
        iny
        iny
        cpy #16
        beq @Continue
        jmp @MultiTileLoop

@Continue:
        ldy z:DP_WEAPON_POOL_PTR
        rts

@ProcessMultiTileID:
                          

        ; --- PROCESSAMENTO DO TILE ID ---
        lda (DP_HERO_LAYOUT_PTR), y     ; ◄ CORREÇÃO: Pega o ID estrito definido em cada struct de frame!
        sta OAMMIRROR, x
        inx
        iny                              

        ; --- PROCESSAMENTO DOS ATRIBUTOS + H-FLIP ---
        lda (DP_HERO_LAYOUT_PTR), y     ; ◄ CORREÇÃO
        sta z:DP_TEMP_00                 
        
        phx
        ldx z:DP_WEAPON_POOL_PTR
        lda a:WeaponStruct::Active, x
        cmp #WEAPON_STATE_EQUIPPED    ;----  0 significa equipado. é, eu sei.,..
        bne @MultiWriteAttributes     ;---  se nao estiver equipado vai pra isso. se estiver, avança aqui sem branch

@SkipGroundPriority:
        ; Agora o fluxo segue direto e limpo para checar a direção do Herói
        lda BigHero + BigHeroStruct::Facing
        beq @MultiWriteAttributes

@MultiApplyHardwareFlip:
        lda z:DP_TEMP_00
        eor #$40                         ; Inverte estritamente o Bit 6 (H-Flip)
        sta z:DP_TEMP_00

@MultiWriteAttributes:
        plx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x                
        inx
        iny                              

        cpy #16
        beq Finish
        jmp @MultiTileLoop
Finish:
        ldy z:DP_WEAPON_POOL_PTR
        rts
.endproc




.proc LoadActiveWeaponToY
        ldx #0
@Loop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @NenhumEquipado

        rep #$20
        .a16
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8

        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        beq @Encontrado

        inx
        inx
        bra @Loop

@Encontrado:
        sty z:DP_HERO_OAM_BACKUP
        rts

@NenhumEquipado:
        ldy #$0000
        sty z:DP_HERO_OAM_BACKUP
        rts
.endproc



;-------------------------------------------------------------------------------
;   ProcessFireAttack (Seleção Dinâmica de Slots de Projétil)
;   Entrada: Y = Endereço absoluto do slot ativo da Pistola
;-------------------------------------------------------------------------------
;-------------------------------------------------------------------------------
;   ProcessFireAttack (Seleção Dinâmica de Slots de Projétil via Bullet_Pool)
;   Entrada: Y = Endereço absoluto do slot ativo da Pistola
;-------------------------------------------------------------------------------
.proc ProcessFireAttack
        ; Só inicia se o temporizador da pistola estiver zerado (evita spam)
        lda a:WeaponStruct::Melee_Timer, y
        bne @Exit

        ; --- BUSCA UM SLOT DE BALA INATIVO NO POOL ---
        ldx #0
@FindBulletSlotLoop:
        cpx #(BULLET_POOL_COUNT * 2)
        bcs @Exit                       ; Todas as balas na tela? Aborta sem gastar cooldown

        rep #$20
        .a16
        lda a:Bullet_Pool, x
        sta z:DP_TEMP_00                ; Salva ponteiro candidato da BulletStruct
        sep #$20
        .a8

        phx
        ldx z:DP_TEMP_00
        lda a:BulletStruct::Active, x
        cmp #BULLET_STATE_INACTIVE
        beq @BulletSlotReady
        plx

        inx
        inx
        bra @FindBulletSlotLoop

@BulletSlotReady:
        plx                             ; Limpa índice do loop da pilha
        ldx z:DP_TEMP_00                ; X = Ponteiro da BulletStruct livre

        ; Configura o cooldown do tiro com 10 frames de duração
        lda #10
        sta a:WeaponStruct::Melee_Timer, y
        lda #$00
        sta a:WeaponStruct::Melee_Frame, y

        ; Copia coordenadas da pistola (Y) para a bala livre (X)
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        sta a:BulletStruct::X_Pos, x
        sep #$20
        .a8

        lda a:WeaponStruct::Y_Pos, y
        sta a:BulletStruct::Y_Pos, x
        lda #$EE
        sta a:BulletStruct::Tile_ID, x
        lda #BULLET_STATE_ACTIVE
        sta a:BulletStruct::Active, x

        ; Efeito sonoro do disparo
        lda #SFX_LIGHTSABER_SWOOSH
        jsr PlaySFX

        ; Direção horizontal baseada no Facing do BigHero
        lda BigHero + BigHeroStruct::Facing
        bne @Esquerda
        lda #BULLET_SPEED
        sta a:BulletStruct::Speed_X, x
        rts
@Esquerda:
        lda #<(-BULLET_SPEED)
        sta a:BulletStruct::Speed_X, x

@Exit:
        rts
.endproc



;-------------------------------------------------------------------------------
;   ProcessMeleeAttack (Isolamento Absoluto de Variáveis)
;   Entrada: Y = Endereço absoluto do slot ativo (WeaponC)
;-------------------------------------------------------------------------------
.proc ProcessMeleeAttack
        ; Só inicia se o temporizador do golpe estiver zerado (evita spam)
        lda a:WeaponStruct::Melee_Timer, y
        bne @Exit

        ; Configura a porretada com 15 frames de duração total
        lda #15
        sta a:WeaponStruct::Melee_Timer, y
        
        ; Inicia no frame de animação 0
        lda #$00
        sta a:WeaponStruct::Melee_Frame, y


@Exit:
        rts
.endproc


;-------------------------------------------------------------------------------
;   UpdateAllWeapons
;   Itera por todo o Weapon_Pool atualizando física, contêiner e melee
;-------------------------------------------------------------------------------
.proc UpdateAllWeapons
        ldx #0
@Loop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @Done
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
        bra @Loop
@Done:
        rts
.endproc

;-------------------------------------------------------------------------------
;   DrawUnequippedWeapon (Helper interno)
;-------------------------------------------------------------------------------
.proc DrawUnequippedWeapon
        lda a:WeaponStruct::Active, y
        cmp #WEAPON_STATE_EQUIPPED
        beq @Skip
        cmp #WEAPON_STATE_INACTIVE
        beq @Skip
        jsr DrawDroppedWeapon
@Skip:
        rts
.endproc

;-------------------------------------------------------------------------------
;   DrawAllGroundWeapons
;   Desenha todas as armas no chão, arremessadas ou no contêiner (exceto na Rave)
;-------------------------------------------------------------------------------
.proc DrawAllGroundWeapons
        lda Rave_Mode_Active
        bne @Done

        ldy #0
@Loop:
        cpy #(WEAPON_POOL_COUNT * 2)
        bcs @Done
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
        bra @Loop
@Done:
        rts
.endproc
