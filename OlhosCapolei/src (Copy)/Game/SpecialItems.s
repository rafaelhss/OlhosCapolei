; =============================================================================
;   File: SpecialItems.s
;   Description: Gerenciamento de Special Items (Power-ups e Colecionaveis)
;   Project: OlhosCapolei
; =============================================================================

.export     ResetSpecialItems
.export     SpawnSpecialItem
.export     UpdateAllSpecialItems
.export     DrawAllSpecialItems
.export     SpecialItem_Pool

.p816
.a8
.i16

.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"

.import SpecialItem1
.import SpecialItem2
.import Camera_X
.import FrameCounter

; --- Constantes Visuais e de Fisica ---
ITEM_TILE_POWERUP       = $84   ; Tile 84, Pagina 0, Paleta 0
ITEM_ATTR_PAGE0_PAL0    = $30   ; Prioridade 3, Paleta 0, Pagina 0 (Bit 0 = 0); 

ITEM_TILE_SUPER         = $E4   ; Tile 16x16 da Página 0 (pode trocar pelo tile do ícone de Super)
ITEM_ATTR_SUPER         = $30   ; Prioridade 3, Paleta 0, Página 0


;--- Ajuste o impulso inicial no topo de SpecialItems.s ---
ITEM_BOUNCE_VEL_Y       = <(-7) ; Sobe ~49px a partir do meio do corpo (~25px acima da cabeca)
ITEM_BOUNCE_RESTITUTION = <(-2) ; Pequeno quique ao tocar o chao


.segment "RODATA"
SpecialItem_Pool:
    .word .loword(SpecialItem1)
    .word .loword(SpecialItem2)

; Atributo OAM (Byte 3) para cada um dos 9 colecionáveis (ID 0 a 8)
; Formato: $30 (Prioridade 3, Página 0) | (Paleta << 1)
Collectible_Attr_Table:
    .byte $30                   ; ID 0 - Paleta 0
    .byte $32                   ; ID 1 - Paleta 1
    .byte $34                   ; ID 2 - Paleta 2
    .byte $36                   ; ID 3 - Paleta 3
    .byte $38                   ; ID 4 - Paleta 4
    .byte $3A                   ; ID 5 - Paleta 5
    .byte $3C                   ; ID 6 - Paleta 6
    .byte $3E                   ; ID 7 - Paleta 7
    .byte $30                   ; ID 8 - Reutiliza Paleta 0 (ou outra paleta livre)


; Layout do Colecionável 32x32 com 5 sprites 16x16:
; Formato: dx, dy, Tile_ID, Flip_Mask ($00 = normal, $40 = Horizontal Flip)
; Ordem OAM: $86 vem primeiro para ficar na frente da base 32x32
Collectible_Layout:
    .byte  8,  4, $86, $00      ; 0: Emblema central (sobrepõe, X+8, Y+4)
    .byte  0,  0, $88, $00      ; 1: Superior Esquerdo
    .byte 16,  0, $88, $40      ; 2: Superior Direito (H-Flip)
    .byte  0, 16, $8A, $00      ; 3: Inferior Esquerdo
    .byte 16, 16, $8A, $40      ; 4: Inferior Direito (H-Flip)


.segment "CODE"

; -----------------------------------------------------------------------------
; ResetSpecialItems - Zera todos os slots no inicio da fase
; -----------------------------------------------------------------------------
.proc ResetSpecialItems
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@Loop:
        cpx #(SPECIAL_ITEM_POOL_COUNT * 2)
        bcs @Done
        rep #$20
        .a16
        lda a:SpecialItem_Pool, x
        tay
        sep #$20
        .a8
        lda #SPECIAL_ITEM_INACTIVE
        sta a:SpecialItemStruct::Active, y
        inx
        inx
        bra @Loop
@Done:
        plp
        rts
.endproc

; -----------------------------------------------------------------------------
; SpawnSpecialItem
; Entrada: Y = Ponteiro 16-bit para MeleeCrabStruct (inimigo que morreu)
;          A (.a8) = Drop_Type (1 = PowerUp, 2 = Colecionavel)
; -----------------------------------------------------------------------------
.proc SpawnSpecialItem
        phy
        sta z:DP_TEMP_00                ; Salva Drop_Type

        ldx #0
@FindSlot:
        cpx #(SPECIAL_ITEM_POOL_COUNT * 2)
        bcs @NoFreeSlot

        rep #$20
        .a16
        lda a:SpecialItem_Pool, x
        tay                             ; Y = SpecialItemStruct livre
        sep #$20
        .a8

        lda a:SpecialItemStruct::Active, y
        cmp #SPECIAL_ITEM_INACTIVE
        beq @SlotFound

        inx
        inx
        bra @FindSlot

@NoFreeSlot:
        ply
        rts

@SlotFound:
        rep #$20
        .a16
        lda 1, s                        ; Recupera ponteiro do inimigo sem desempilhar
        tax

        lda a:MeleeCrabStruct::X_Pos, x
        clc
        adc #16                         ; Centraliza no corpo de 48px do inimigo
        sta a:SpecialItemStruct::X_Pos, y
        sep #$20
        .a8

        lda #ITEM_BOUNCE_VEL_Y
        sta a:SpecialItemStruct::Vel_Y, y
        lda #SPECIAL_ITEM_ACTIVE
        STA a:SpecialItemStruct::Active, y
        LDA #ITEM_LIFETIME_TICKS
        sta a:SpecialItemStruct::Life_Timer, y

        ; --- Calcula o Y do "pé no chão" em DP_TEMP_01 ---
        ; Se o inimigo morreu no ar (Y_Pos < 96, acima da rua), força o chão no meio da rua!
        lda a:MeleeCrabStruct::Y_Pos, x
        cmp #96                         ; #STREET_TOP_Y (topo caminhável da rua)
        bcc @UseGroundStreetY

        ; Inimigo estava na rua: pé = Y_Pos + 64
        clc
        adc #64
        bra @SaveFootY

@UseGroundStreetY:
        ; Inimigo estava voando no ar: força o item a cair até o meio da rua (Y = 176)
        lda #176

@SaveFootY:
        sta z:DP_TEMP_01

        lda z:DP_TEMP_00
        cmp #DROP_TYPE_COLLECTIBLE
        beq @SetupCollectible
        cmp #DROP_TYPE_SUPER
        beq @SetupSuperItem

@SetupPowerUp:
        ; 1) Chão onde vai parar = Pé no chão - altura do item (16)
        lda z:DP_TEMP_01
        sec
        sbc #16
        sta a:SpecialItemStruct::Base_Ground_Y, y

        ; 2) Posição inicial = Meio do inimigo no ar (Y_Pos + 24)
        lda a:MeleeCrabStruct::Y_Pos, x
        clc
        adc #24
        sta a:SpecialItemStruct::Y_Pos, y

        lda #0
        sta a:SpecialItemStruct::Type, y
        lda #1
        sta a:SpecialItemStruct::Tile_Size, y
        lda #ITEM_TILE_POWERUP
        sta a:SpecialItemStruct::Tile_ID, y
        ply
        rts

@SetupSuperItem:
        ; 1) Chão onde vai parar = Pé no chão - altura do item (16)
        lda z:DP_TEMP_01
        sec
        sbc #16
        sta a:SpecialItemStruct::Base_Ground_Y, y

        ; 2) Posição inicial = Meio do inimigo no ar (Y_Pos + 24)
        lda a:MeleeCrabStruct::Y_Pos, x
        clc
        adc #24
        sta a:SpecialItemStruct::Y_Pos, y

        lda #2                          ; Type 2 = Item de Super (16x16)
        sta a:SpecialItemStruct::Type, y
        lda #1
        sta a:SpecialItemStruct::Tile_Size, y
        lda #ITEM_TILE_SUPER
        sta a:SpecialItemStruct::Tile_ID, y
        ply
        rts

@SetupCollectible:
        ; Copia o ID (0..8) do inimigo (X) para o item (Y)
        lda a:MeleeCrabStruct::Collectible_ID, x
        sta a:SpecialItemStruct::Collectible_ID, y

        ; 1) Chão onde vai parar = Pé no chão - altura do item (32)
        lda z:DP_TEMP_01
        sec
        sbc #32
        sta a:SpecialItemStruct::Base_Ground_Y, y

        ; 2) Posição inicial = Meio do inimigo no ar (Y_Pos + 16)
        lda a:MeleeCrabStruct::Y_Pos, x
        clc
        adc #16
        sta a:SpecialItemStruct::Y_Pos, y

        lda #1
        sta a:SpecialItemStruct::Type, y
        lda #4
        sta a:SpecialItemStruct::Tile_Size, y
        lda #$86
        sta a:SpecialItemStruct::Tile_ID, y
        ply
        rts

.endproc

; -----------------------------------------------------------------------------
; UpdateAllSpecialItems - Fisica de bounce vertical (X fixo)
; -----------------------------------------------------------------------------
.proc UpdateAllSpecialItems
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #0
@Loop:
        cpx #(SPECIAL_ITEM_POOL_COUNT * 2)
        bcs @Done

        phx
        rep #$20
        .a16
        lda a:SpecialItem_Pool, x
        tay
        sep #$20
        .a8
        jsr UpdateSingleSpecialItem
        plx

        inx
        inx
        bra @Loop
@Done:
        plp
        rts
.endproc

.proc UpdateSingleSpecialItem
        lda a:SpecialItemStruct::Active, y
        cmp #SPECIAL_ITEM_ACTIVE
        bne @Done
       
        ; Decrementa Life_Timer a cada 4 frames (600 frames = 10 segundos)
        lda FrameCounter
        and #$03
        bne @CheckRest
        
        LDA a:SpecialItemStruct::Life_Timer, y
        sec
        sbc #1
        sta a:SpecialItemStruct::Life_Timer, y
        BNE @CheckRest
        
        ; Tempo esgotado: desativa o item e libera o slot
        lda #SPECIAL_ITEM_INACTIVE
        sta a:SpecialItemStruct::Active, y
        rts

@CheckRest:
        ; Se Vel_Y == 0 E ja esta na altura exata do chao, esta em repouso
        lda a:SpecialItemStruct::Vel_Y, y
        bne @MoveY
        lda a:SpecialItemStruct::Y_Pos, y
        cmp a:SpecialItemStruct::Base_Ground_Y, y
        beq @Done

@MoveY:
        ; Move apenas no eixo Y (X_Pos permanece constante)
        lda a:SpecialItemStruct::Y_Pos, y
        clc
        adc a:SpecialItemStruct::Vel_Y, y
        sta a:SpecialItemStruct::Y_Pos, y

        ; Gravidade: +1 a cada 2 frames
        lda FrameCounter
        and #$01
        bne @CheckGround
        lda a:SpecialItemStruct::Vel_Y, y
        clc
        adc #1
        sta a:SpecialItemStruct::Vel_Y, y

@CheckGround:
        lda a:SpecialItemStruct::Vel_Y, y
        bmi @Done                       ; Ainda subindo

        lda a:SpecialItemStruct::Y_Pos, y
        cmp a:SpecialItemStruct::Base_Ground_Y, y
        bcc @Done

        ; Atingiu o chao
        lda a:SpecialItemStruct::Base_Ground_Y, y
        sta a:SpecialItemStruct::Y_Pos, y

        lda a:SpecialItemStruct::Vel_Y, y
        cmp #4                          ; <-- Mude de #3 para #4 para encerrar o segundo quique
        bcc @StopBounce

        lda #ITEM_BOUNCE_RESTITUTION
        sta a:SpecialItemStruct::Vel_Y, y
        rts

@StopBounce:
        lda #0
        sta a:SpecialItemStruct::Vel_Y, y
@Done:
        rts

.endproc

; -----------------------------------------------------------------------------
; DrawAllSpecialItems - Renderiza Power-up (16x16) ou Colecionavel (32x32)
; Entrada/Saida: X = indice atual na OAMMIRROR
; -----------------------------------------------------------------------------
.proc DrawAllSpecialItems
        ldy #0
@Loop:
        cpy #(SPECIAL_ITEM_POOL_COUNT * 2)
        bcs @Done

        phy
        rep #$20
        .a16
        lda a:SpecialItem_Pool, y
        tay
        sep #$20
        .a8
        jsr DrawSingleSpecialItem
        ply

        iny
        iny
        bra @Loop
@Done:
        rts
.endproc

.proc DrawSingleSpecialItem
        lda a:SpecialItemStruct::Active, y
        cmp #SPECIAL_ITEM_ACTIVE
        bne @Skip
        
        ; Nos ultimos 2 segundos (Life_Timer <= 30), pisca a cada 4 frames
        lda a:SpecialItemStruct::Life_Timer, y
        cmp #ITEM_BLINK_TICKS + 1
        bcs @CalcScreenX
        lda FrameCounter
        and #$04
        bne @Skip

@CalcScreenX:
        ; Calcula Screen_X base (16-bit)
        rep #$20
        .a16
        lda a:SpecialItemStruct::X_Pos, y
        sec
        sbc Camera_X
        sta z:DP_TEMP_00                ; Screen_X base
        sep #$20
        .a8

        LDA a:SpecialItemStruct::Type, y
        cmp #1
        beq @DrawCollectible32x32
        cmp #2
        beq @DrawSuperItem16x16


@DrawPowerUp16x16:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp #256
        sep #$20
        .a8
        bcs @Skip

        sta OAMMIRROR, x                ; Byte 0: X
        inx
        lda a:SpecialItemStruct::Y_Pos, y
        sta OAMMIRROR, x                ; Byte 1: Y
        inx
        lda #ITEM_TILE_POWERUP          ; Byte 2: Tile $84
        sta OAMMIRROR, x
        inx
        lda #ITEM_ATTR_PAGE0_PAL0       ; Byte 3: Pagina 0, Paleta 0, Prioridade 3
        sta OAMMIRROR, x
        inx
@Skip:
        rts


@DrawSuperItem16x16:
        rep #$20
        .a16
        lda z:DP_TEMP_00
        cmp #256
        sep #$20
        .a8
        bcs @SkipSuper

        sta OAMMIRROR, x                ; Byte 0: X
        inx
        lda a:SpecialItemStruct::Y_Pos, y
        sta OAMMIRROR, x                ; Byte 1: Y
        inx
        lda #ITEM_TILE_SUPER            ; Byte 2: Tile ID
        sta OAMMIRROR, x
        inx
        lda #ITEM_ATTR_SUPER            ; Byte 3: Paleta 2, Prioridade 3, Página 0
        sta OAMMIRROR, x
        inx
@SkipSuper:
        rts

@DrawCollectible32x32:
        lda a:SpecialItemStruct::Y_Pos, y
        sta z:DP_TEMP_02                ; Base Screen_Y

        ; Busca o atributo OAM (paleta) correspondente ao Collectible_ID (0..8)
        lda a:SpecialItemStruct::Collectible_ID, y
        phx                             ; Salva índice X da OAMMIRROR
        tax
        lda a:Collectible_Attr_Table, x
        sta z:DP_TEMP_03                ; Atributo base (Paleta, Página 0, Prioridade 3)
        plx                             ; Restaura índice X da OAMMIRROR

        ldy #0                          ; Índice na tabela Collectible_Layout (0, 4, 8, 12, 16)
@TileLoop:
        cpy #20                         ; 5 tiles * 4 bytes = 20 bytes
        bcs @Done32x32

        ; Screen_X do sub-tile = Base Screen_X + dx
        rep #$20
        .a16
        lda a:Collectible_Layout, y
        and #$00FF
        clc
        adc z:DP_TEMP_00
        cmp #256
        sep #$20
        .a8
        bcs @NextSubTile                ; Culling horizontal por sub-tile

        sta OAMMIRROR, x                ; Byte 0: X
        inx

        ; Screen_Y do sub-tile = Base Screen_Y + dy
        lda a:Collectible_Layout + 1, y
        clc
        adc z:DP_TEMP_02
        sta OAMMIRROR, x                ; Byte 1: Y
        inx

        ; Tile_ID ($86, $88 ou $8A)
        lda a:Collectible_Layout + 2, y
        sta OAMMIRROR, x                ; Byte 2: Tile ID
        inx

        ; Atributos = Atributo base (paleta) | Flip_Mask ($00 ou $40)
        lda z:DP_TEMP_03
        ora a:Collectible_Layout + 3, y
        sta OAMMIRROR, x                ; Byte 3: Attr
        inx

@NextSubTile:
        iny
        iny
        iny
        iny
        bra @TileLoop

@Done32x32:
        rts

.endproc
