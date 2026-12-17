; -----------------------------------------------------------------------------
;   File: Bullet.s
;   Description: Unified Bullet Physics & OAM Rendering (Bullet_Pool)
;   Project: OlhosCapolei
; -----------------------------------------------------------------------------

.p816
.a8
.i16

;----- Exports -----------------------------------------------------------------
.export     UpdateAllBullets
.export     DrawAllBullets
.export Bullet_Pool

;----- Imports -----------------------------------------------------------------
.import     Bullet, Bullet2
.import     Camera_X

;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.INCLUDE    "MemoryMapWRAM.inc"

.segment "RODATA"
Bullet_Pool:
        .word .loword(Bullet)
        .word .loword(Bullet2)



.segment "CODE"

; =============================================================================
;   UpdateAllBullets
;   Itera sobre Bullet_Pool e atualiza a física de cada projétil ativo
; =============================================================================
.proc UpdateAllBullets
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@Loop:
        cpx #(BULLET_POOL_COUNT * 2)
        bcs @Done

        phx
        rep #$20
        .a16
        lda a:Bullet_Pool, x
        tay                             ; Y = Ponteiro para BulletStruct atual
        sep #$20
        .a8

        jsr MoveBulletInstance

        plx
        inx
        inx
        bra @Loop

@Done:
        plp
        rts
.endproc

; =============================================================================
;   DrawAllBullets
;   Itera sobre Bullet_Pool e desenha os projéteis ativos na OAM
;   Entrada/Saída: X = Índice atual na OAM_Buffer
; =============================================================================
.proc DrawAllBullets
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldy #0
@Loop:
        cpy #(BULLET_POOL_COUNT * 2)
        bcs @Done

        phy                             ; Preserva índice do loop de balas
        rep #$20
        .a16
        lda a:Bullet_Pool, y            
        tay                             ; Y = Ponteiro para BulletStruct atual
        sep #$20
        .a8


        jsr DrawBulletInstance          ; Consome/atualiza X na OAM

        ply
        iny
        iny
        bra @Loop

@Done:
        plp
        rts
.endproc

.proc MoveBulletInstance
        lda a:BulletStruct::Active, y
        cmp #BULLET_STATE_ACTIVE
        beq @IsActive
        rts

@IsActive:
        ; 1. Soma Speed_X com extensão de sinal (8-bit signed -> 16-bit)
        lda a:BulletStruct::Speed_X, y
        rep #$20
        .a16
        and #$00FF
        bit #$0080
        beq @PositiveSpeed
        ora #$FF00                      ; Extensão de sinal negativo
@PositiveSpeed:
        clc
        adc a:BulletStruct::X_Pos, y
        sta a:BulletStruct::X_Pos, y

        ; 2. Verifica limites da câmera (-64px a +320px)
        sec
        sbc Camera_X                    ; A = Screen_X (16-bit)
        cmp #$FFC0                      ; Entre -64 ($FFC0) e -1 ($FFFF)?
        bcs @KeepActive16
        cmp #(SCREEN_RIGHT + 64)        ; >= 320 ($0140)?
        bcs @Deactivate16

@KeepActive16:
        sep #$20
        .a8
        rts



@Deactivate16:
        sep #$20
        .a8
        lda #BULLET_STATE_INACTIVE
        sta a:BulletStruct::Active, y
        rts
.endproc

.proc DrawBulletInstance
        lda a:BulletStruct::Active, y
        cmp #BULLET_STATE_ACTIVE
        beq @Visible
        rts

@Visible:
        ; Calcula Screen_X = X_Pos - Camera_X
        rep #$20
        .a16
        lda a:BulletStruct::X_Pos, y
        sec
        sbc Camera_X

        ; Desenha apenas dentro da área visível 0..255 (evita wrap nas bordas)
        cmp #256
        bcs @Clipped16

        sta z:DP_TEMP_00                ; Salva Screen_X (0..255)
        sep #$20
        .a8

        lda z:DP_TEMP_00
        sta a:OAMMIRROR, x              ; Byte 0: X_Pos

        lda a:BulletStruct::Y_Pos, y
        sta a:OAMMIRROR + 1, x          ; Byte 1: Y_Pos

        lda a:BulletStruct::Tile_ID, y
        sta a:OAMMIRROR + 2, x          ; Byte 2: Tile_ID

        ; Byte 3: Prioridade 2 ($20) + H-Flip ($40) se Speed_X < 0
        lda a:BulletStruct::Speed_X, y
        bmi @FlipLeft
        lda #$20
        bra @WriteAttr
@FlipLeft:
        lda #$60
@WriteAttr:
        sta a:OAMMIRROR + 3, x

        inx
        inx
        inx
        inx
        rts

@Clipped16:
        sep #$20
        .a8
        rts
.endproc
