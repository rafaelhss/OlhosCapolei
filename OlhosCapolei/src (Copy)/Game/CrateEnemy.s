

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"


.export     MoveCrateEnemy
.import     UpdateDyingState

.segment "CODE"

; =============================================================================
;   MoveCrateEnemy - IA Estática da Pirâmide de Caixas (4-3-2-1)
;   Entrada: Ponteiro da struct em 3,s
; =============================================================================
.proc MoveCrateEnemy
        rep #$20
        .a16
        lda 3,s
        tay
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        beq @Done

         CMP #STATE_DYING
        bne @Alive
        ; Zera Knockback_Vel_X e HurtTimer para a animação LEGO aparecer firme
        lda #0
        sta a:MeleeCrabStruct::Knockback_Vel_X, y
        sta a:MeleeCrabStruct::HurtTimer, y
        jsr UpdateDyingState
        rts


@Alive:
        ; Garante que esteja sempre em STATE_WALKING (parada) e olhando p/ direita (sem H-Flip)
        lda #STATE_WALKING
        sta a:MeleeCrabStruct::State, y
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        lda #0
        sta a:MeleeCrabStruct::HurtTimer, y

        ; Atualiza Hurtbox cobrindo a pirâmide (largura ~55px, altura 55px dentro do box 48x64)
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sta a:MeleeCrabStruct::Hurtbox_X1, y
        clc
        adc #55
        sta a:MeleeCrabStruct::Hurtbox_X2, y
        sep #$20
        .a8

        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #9                          ; Topo da caixa mais alta (64 - 55 = 9)
        sta a:MeleeCrabStruct::Hurtbox_Y1, y
        lda a:MeleeCrabStruct::Y_Pos, y
        clc
        adc #64                         ; Base no chão (alinhada ao Y-Sort!)
        sta a:MeleeCrabStruct::Hurtbox_Y2, y

@Done:
        rts
.endproc
