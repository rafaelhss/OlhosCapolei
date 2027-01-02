;----- Exports -----------------------------------------------------------------
.export     InitMenuScreen
.export     UpdateMenu
.export     UpdateBG3HUD
.export     DrawHUDPortraits
.export     ClearBG3Tilemap
.export     DrawHUDCollectibles
.export     UpdateTechnoText
.export     UpdateGoSignAnim
.export     DrawBossVictorySummary



;----- Imports -----------------------------------------------------------------
.import     BigHero
.import     InitDemo
.import     Game_State
.import     Current_Stage
.import     HUD_Last_Enemy_Ptr
.import     HUD_Dirty_Flag
.import     SlowMo_Counter
.import     GameOver_Shown
.import     Mosaic_Level
.import     Mosaic_Timer
.import     Collectibles_Count
.import     FrameCounter, Go_Sign_Timer, Go_Sign_Dirty
.import     Camera_Lock_X
.import     Rave_Mode_Active
.import     Techno_Text_Drawn
.import     HideUnusedOAMSlots
.import     Go_Quote_Mode
.import     Stage_Timer_Sec, Stage_Timer_Min
.import     Stage_Attacks_Total, Stage_Attacks_Landed, Stage_Damage_Taken, Victory_Summary_Drawn
.import     Stage_Fade_In
.import     Boss_Arena_Active
.import     Boss_Transition_Timer




;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"
.INCLUDE    "Registers.inc"
.INCLUDE "SkyArena.inc"


.segment "RODATA"

; ==============================================================================
; TEXTOS DO SUMÁRIO (Mesmo formato explícito do STRONGER THAN YESTERDAY!)
; ==============================================================================
Victory_Lbl_Clear:
        .byte CHR_S, CHR_T, CHR_A, CHR_G, CHR_E, CHR_SPACE, CHR_C, CHR_L, CHR_E, CHR_A, CHR_R, CHR_EXCL ; "STAGE CLEAR!" (12)

Victory_Lbl_Time:
        .byte CHR_T, CHR_I, CHR_M, CHR_E, CHR_SPACE, CHR_SPACE ; "TIME  " (6)

Victory_Lbl_Hits:
        .byte CHR_H, CHR_I, CHR_T, CHR_S, CHR_SPACE, CHR_SPACE ; "HITS  " (6)

Victory_Lbl_Ratio:
        .byte CHR_R, CHR_A, CHR_T, CHR_I, CHR_O, CHR_SPACE ; "RATIO " (6)

Victory_Lbl_Dmg:
        .byte CHR_D, CHR_A, CHR_M, CHR_A, CHR_G, CHR_E ; "DAMAGE" (6)

Victory_Lbl_Pct:
        .byte CHR_SPACE, CHR_PERCENT, CHR_SPACE, CHR_SPACE ; " %  " (4 bytes)

Victory_Lbl_Start:
        .byte CHR_P, CHR_R, CHR_E, CHR_S, CHR_S, CHR_SPACE, CHR_S, CHR_T, CHR_A, CHR_R, CHR_T ; "PRESS START" (11)


; --- CONFIGURAÇÃO DO AVISO "GO GO GO!" (64x64 no BG3) ---
GO_BG3_COL        = 23          ; Posição X (0..24) -> 23 * 8 = 184px (canto direito)
GO_BG3_ROW        = 5           ; Posição Y (0..20) -> 5 * 8  = 40px (levemente superior)
GO_ANIM_MASK      = $08         ; Velocidade da animação ($08 = troca a cada 8 frames; $10 = 16 frames)
GO_TILE_BASE      = $20         ; Sprite da Britney (tiles $20..$97)
BOSS_GO_TILE_BASE = $88         ; Sprite do Chefe na arena (tiles $88..$FF)
BOSS2_GO_TILE_BASE = $A0        ; Sprite do Chefe 2.5 na arena (tiles $A0..$FF, 32x64)



; =============================================================================
;   MAPEAMENTO DE TILES DO HUDBG3.CHR
; =============================================================================
CHR_SPACE     = $00
CHR_A         = $01
CHR_B         = $02
CHR_C         = $03
CHR_D         = $04
CHR_E         = $05
CHR_F         = $06
CHR_G         = $07
CHR_H         = $08
CHR_I         = $09
CHR_J         = $0A
CHR_K         = $0B
CHR_L         = $0C
CHR_M         = $0D
CHR_N         = $0E
CHR_O         = $0F
CHR_P         = $10
CHR_Q         = $11
CHR_R         = $12
CHR_S         = $13
CHR_T         = $14
CHR_U         = $15
CHR_V         = $16
CHR_W         = $17
CHR_X         = $18
CHR_Y         = $19
CHR_Z         = $1A
CHR_EXCL      = $1B             ; '!'
CHR_QUEST     = $1C             ; '?'
CHR_COMMA     = $1F             ; ','
CHR_PERCENT   = $2F             ; '%'
CHR_1         = $49             ; '1'
CHR_2         = $4A             ; '2'
CHR_3         = $4B             ; '3'
CHR_4         = $4C             ; '4'



TILE_BAR_EMPTY  = $28           ; Barra vazia
TILE_BAR_FULL   = $29           ; Barra cheia
TILE_SOLID_BLK  = $2A           ; Bloco sólido (faixa Game Over)



; =============================================================================
;   MAPEAMENTO ASCII -> TILES DA FONTE BG3 (ca65 .charmap)
;   (NÃO DUPLICAR EM OUTRO LUGAR DO ARQUIVO!)
; =============================================================================
.charmap ' ', $00
.charmap 'A', $01
.charmap 'B', $02
.charmap 'C', $03
.charmap 'D', $04
.charmap 'E', $05
.charmap 'F', $06
.charmap 'G', $07
.charmap 'H', $08
.charmap 'I', $09
.charmap 'J', $0A
.charmap 'K', $0B
.charmap 'L', $0C
.charmap 'M', $0D
.charmap 'N', $0E
.charmap 'O', $0F
.charmap 'P', $10
.charmap 'Q', $11
.charmap 'R', $12
.charmap 'S', $13
.charmap 'T', $14
.charmap 'U', $15
.charmap 'V', $16
.charmap 'W', $17
.charmap 'X', $18
.charmap 'Y', $19
.charmap 'Z', $1A
.charmap '!', $1B
.charmap '?', $1C
.charmap ',', $1F

; Dígitos injetados em $48..$4F (0..7) e $58..$59 (8..9)
.charmap '0', $48
.charmap '1', $49
.charmap '2', $4A
.charmap '3', $4B
.charmap '4', $4C
.charmap '5', $4D
.charmap '6', $4E
.charmap '7', $4F
.charmap '8', $58
.charmap '9', $59




.MACRO BritneyQuote labelName, line1, line2
    .if .strlen(line1) <> 13
        .error .sprintf("BritneyQuote (%s): Linha 1 deve ter exatamente 13 caracteres!", .string(labelName))
    .endif
    .if .strlen(line2) <> 13
        .error .sprintf("BritneyQuote (%s): Linha 2 deve ter exatamente 13 caracteres!", .string(labelName))
    .endif

    .ident(.concat(.string(labelName), "_L1")): .byte line1
    .ident(.concat(.string(labelName), "_L2")): .byte line2
.endmacro


GO_BG3_ATTR     = $28           ; Prioridade 1 + Sub-paleta 2 do BG3

GO_TEXT_ROW1    = GO_BG3_ROW + 8        ; Linha imediatamente abaixo do retrato
GO_TEXT_COL1    = GO_BG3_COL - 4        ; 13 caracteres
GO_TEXT_ROW2    = GO_BG3_ROW + 9        ; Segunda linha do texto

; =============================================================================
;   TABELA DE LEGENDAS DA BRITNEY / CHEFE (2 linhas x 13 tiles por frase)
;   Cada entrada ocupa 4 bytes: .word Line1_Ptr, Line2_Ptr
; =============================================================================
Britney_Quotes_Table:
        .word .loword(Quote0_L1), .loword(Quote0_L2)    ; 0: GIMME MORE
        .word .loword(Quote1_L1), .loword(Quote1_L2)    ; 1: TECHNO PARTY
        .word .loword(Quote2_L1), .loword(Quote2_L2)    ; 2: ANDAR E ATACAR
        .word .loword(Quote3_L1), .loword(Quote3_L2)    ; 3: DEFESA (BOTÃO L)
        .word .loword(Quote4_L1), .loword(Quote4_L2)    ; 4: ESTRELA (BOTÃO B)
        .word .loword(Quote5_L1), .loword(Quote5_L2)    ; 5: CONTÊINER (R)
        .word .loword(Quote6_L1), .loword(Quote6_L2)    ; 6: SUPER TECHNO
        .word .loword(Quote7_L1), .loword(Quote7_L2)    ; 7: VITORIA CHEFE 1.5
        .word .loword(Quote8_L1), .loword(Quote8_L2)    ; 8: FALA DE ENTRADA DO CHEFE
        .word .loword(Quote9_L1), .loword(Quote9_L2)    ; 9: FALA DE ENTRADA DO CHEFE 2.5


BritneyQuote Quote0, "'GIMME, GIMME", "   MORE!'    "
BritneyQuote Quote1, "'LET'S HAVE A", "TECHNO PARTY!"

BritneyQuote Quote2, "DPAD TO WALK ", "Y TO ATTACK! "
BritneyQuote Quote3, "HOLD L BUTTON", "TO BLOCK HIT!"
BritneyQuote Quote4, "PRESS B TO   ", "DODGE ENEMY! "
BritneyQuote Quote5, "X TO GRAB    ", "R TO STORE!  "
BritneyQuote Quote6, "FULL METER?  ", "PRESS A!     "
BritneyQuote Quote7, "STRONGER THAN", "  YESTERDAY! "
BritneyQuote Quote8, "WE ONLY HERE ", " 2 MAKE U GO!"
BritneyQuote Quote9, " GET MENTAL  ", "IN THE HOUSE!"



; Linha central do banner Game Over (14 tiles: 2 pretos + "GAME OVER" + 3 pretos)
GameOver_Banner_Row:
        .byte TILE_SOLID_BLK, TILE_SOLID_BLK
        .byte CHR_G, CHR_A, CHR_M, CHR_E, TILE_SOLID_BLK
        .byte CHR_O, CHR_V, CHR_E, CHR_R
        .byte TILE_SOLID_BLK, TILE_SOLID_BLK, TILE_SOLID_BLK


; --- Constantes dos 9 Slots de Colecionáveis abaixo do Life do BOY ---
HUD_COLL_START_X    = 16        ; Alinhado com a cabeça do BOY no HUD (X = 16)
HUD_COLL_START_Y    = 42        ; Logo abaixo da barra de vida do BOY
HUD_COLL_TILE_ID    = $86       ; Tile 86 (16x16)
HUD_COLL_ATTR       = $30       ; Página 0, Paleta 0, Prioridade 3

; Tabela de nomes dos inimigos no BG3 (5 tiles cada)
Enemy_HUD_Names:
        .byte CHR_V, CHR_A, CHR_D, CHR_E, CHR_R         ; 0: "VADER"
        .byte CHR_R, CHR_A, CHR_P, CHR_A, CHR_SPACE     ; 1: "RAPA "
        .byte CHR_D, CHR_E, CHR_N, CHR_G, CHR_SPACE     ; 2: "DENG "
        .byte CHR_P, CHR_E, CHR_N, CHR_N, CHR_Y         ; 3: "PENNY"


; Tabela de tiles da cabeça dos inimigos na OAM (2 tiles 16x16 por tipo)
Enemy_HUD_Portraits:
        .byte $02, $04                  ; 0: ENEMY_TYPE_VADER
        .byte $E2, $E4                  ; 1: ENEMY_TYPE_RAPA
        .byte $06, $08                  ; 2: ENEMY_TYPE_DENGUE
        .byte $48, $4A                  ; 3: ENEMY_TYPE_PENNY



Menu_Text_Tutorial:
        .byte CHR_T, CHR_U, CHR_T, CHR_O, CHR_R, CHR_I, CHR_A, CHR_L
Menu_Text_Stage1:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_1
Menu_Text_Stage1_5:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_1, CHR_SPACE, CHR_1
Menu_Text_Stage2:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_2
Menu_Text_Stage2_5:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_2, CHR_SPACE, CHR_2
Menu_Text_Stage3:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_3
Menu_Text_Stage4:
        .byte CHR_F, CHR_A, CHR_S, CHR_E, CHR_SPACE, CHR_4

; Posição Y da cabeça do BigHero no menu (0=Tutorial, 1=Fase 1, 2=Fase 1.5, 3=Fase 2, 4=Fase 2.5, 5=Fase 3, 6=Fase 4)
Menu_Cursor_Y_Table:
        .byte 80, 96, 112, 128, 144, 160, 176




Super_Party_Text:
        .byte CHR_T, CHR_E, CHR_C, CHR_H, CHR_N, CHR_O, CHR_SPACE
        .byte CHR_P, CHR_A, CHR_R, CHR_T, CHR_Y


; --- TEXTO "TECHNO" 16x16 (12x2 TILES) NO CENTRO DA TELA ---
TECHNO_ROW1_ADDR = $51EA        ; Linha 15, Coluna 10 ($5000 + 15*32 + 10)
TECHNO_ROW2_ADDR = $520A        ; Linha 16, Coluna 10 ($5000 + 16*32 + 10)


Techno_Top_Tiles:
        .byte $E0, $E1, $E4, $E5, $E8, $E9, $EC, $ED, $F0, $F1, $F4, $F5
Techno_Bot_Tiles:
        .byte $E2, $E3, $E6, $E7, $EA, $EB, $EE, $EF, $F2, $F3, $F6, $F7


.segment "CODE"

; -----------------------------------------------------------------------------
; DrawHUDCollectibles
; Desenha até 9 ícones 16x16 (Tile $86, Paleta 0) abaixo do life do BOY
; Entrada/Saída: X = índice atual na OAMMIRROR (preserva e avança X)
; -----------------------------------------------------------------------------
.proc DrawHUDCollectibles
        LDA Rave_Mode_Active
        BNE @Done
        
        lda Collectibles_Count
        beq @Done                       ; Se 0 coletados, não desenha nada

        cmp #COLLECTIBLE_MAX_COUNT + 1
        bcc @ValidCount
        lda #COLLECTIBLE_MAX_COUNT
@ValidCount:
        sta z:DP_TEMP_00                ; Contador de ícones restantes a desenhar
        lda #HUD_COLL_START_X
        sta z:DP_TEMP_01                ; Posição X inicial (16px)

@Loop:
        lda z:DP_TEMP_01
        sta OAMMIRROR, x                ; Byte 0: Screen_X
        inx

        lda #HUD_COLL_START_Y
        sta OAMMIRROR, x                ; Byte 1: Screen_Y
        inx

        lda #HUD_COLL_TILE_ID
        sta OAMMIRROR, x                ; Byte 2: Tile $86
        inx

        lda #HUD_COLL_ATTR
        sta OAMMIRROR, x                ; Byte 3: Paleta 0, Página 0, Prioridade 3
        inx

        ; Avança 16 pixels para o próximo slot
        lda z:DP_TEMP_01
        clc
        adc #16
        sta z:DP_TEMP_01

        dec z:DP_TEMP_00
        bne @Loop

@Done:
        rts
.endproc


; =============================================================================
;   ClearBG3Tilemap
;   Zera os 1024 entries do Tilemap do BG3 ($5000 a $53FF) com Tile $00
;   Requer: Tela em Forced Blank ($80 em INIDISP) ou V-Blank, .i16
; =============================================================================
.proc ClearBG3Tilemap
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda #$80
        sta VMAINC
        ldx #$5000
        stx VMADDL

        ldx #0
@Loop:
        stz VMDATAL
        stz VMDATAH
        inx
        cpx #1024                       ; 32x32 tiles = 1024 entries
        bcc @Loop

        plp
        rts
.endproc


; =============================================================================
;   DrawHUDPortraits
;   Desenha os retratos 32x16 do Herói (esq) e último inimigo atingido (dir)
;   Entrada/Saída: X = Índice atual do OAMMIRROR
; =============================================================================
.proc DrawHUDPortraits
        php
        sep #$20
        rep #$10
        .a8
        .i16

        LDA Rave_Mode_Active
        beq @ContinuePortraits
        plp
        rts
@ContinuePortraits:
        ; --- 1. CABEÇA DO HERÓI NO CANTO SUPERIOR ESQUERDO (X = 8 e 24, Y = 16) ---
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

        ; Busca os 2 tiles da cabeça via tabela Enemy_HUD_Portraits
        lda a:MeleeCrabStruct::Enemy_Type, y
        asl                             ; Multiplica Enemy_Type por 2
        rep #$20
        .a16
        and #$00FF                      ; Zera o byte alto (B) antes de TAY!
        tay
        sep #$20
        .a8
        lda a:Enemy_HUD_Portraits, y
        sta z:DP_TEMP_00
        lda a:Enemy_HUD_Portraits + 1, y
        sta z:DP_TEMP_01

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
        lda #$31                        ; Página 1 / Paleta 0, Prioridade 3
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
        plp
        rts

@Done16:
        sep #$20
        .a8
@Done:
        plp
        rts
.endproc


; =============================================================================
;   InitMenuScreen
;   Configura o BG3 em Mode 1 e desenha a tela de seleção de fase
; =============================================================================
.proc InitMenuScreen
        php
        rep #$10
        sep #$20
        .i16
        .a8

        stz Stage_Fade_In               ; Cancela qualquer fade-in pendente antes do Forced Blank!
        lda #$80                        ; Forced Blank (desliga a tela para mexer na VRAM/CGRAM)
        sta INIDISP

        stz Mosaic_Level
        stz Mosaic_Timer
        stz MOSAIC                      ; Desliga o mosaico ($2106 = $00)

        ; --- LIMPA O TILEMAP DO BG3 ($5000 a $53FF) ---
        jsr ClearBG3Tilemap

        ; Reseta flags de Game Over, Slow-Mo e HUD
        stz GameOver_Shown
        stz SlowMo_Counter
        stz HUD_Dirty_Flag
        stz Current_Stage
        stz BigHero + BigHeroStruct::Super_Meter

        stz Go_Sign_Timer
        stz Go_Sign_Dirty
        stz Victory_Summary_Drawn

        rep #$20
        .a16
        lda #$FFFF
        sta Camera_Lock_X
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

        ; --- PALETA DO MENU (Cor 0 = Azul escuro, Cor 1 = Amarelo/Ouro) ---
        stz CGADD
        lda #$00                        ; Low byte do azul original do céu (ex: $6000)
        sta CGDATA
        lda #$60                        ; High byte do azul original do céu
        sta CGDATA

        lda #5                          ; Índice 5 = Cor 1 da Paleta 1 (2bpp)
        sta CGADD

        ; Cor 1 da Paleta 1: Branco ($7FFF)
        lda #$FF
        sta CGDATA
        lda #$7F
        sta CGDATA

        ; Cor 2 da Paleta 1: Azul Claro / Ciano ($7EE0)
        lda #$E0
        sta CGDATA
        lda #$7E
        sta CGDATA

        ; Cor 3 da Paleta 1: Amarelo Ouro ($03FF)
        lda #$FF
        sta CGDATA
        lda #$03
        sta CGDATA


        ; --- ESCREVE "TUTORIAL" NA LINHA 10, COLUNA 12 ($514C) ---
        ldx #$514C
        stx VMADDL
        ldy #0
@WriteTutorialLoop:
        lda a:Menu_Text_Tutorial, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #8
        bcc @WriteTutorialLoop

        ; --- ESCREVE "FASE 1" NA LINHA 12, COLUNA 13 ($518D) ---
        ldx #$518D
        stx VMADDL
        ldy #0
@WriteStage1Loop:
        lda a:Menu_Text_Stage1, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage1Loop

        ; --- ESCREVE "FASE 1 5" NA LINHA 14, COLUNA 12 ($51CC) ---
        ldx #$51CC
        stx VMADDL
        ldy #0
@WriteStage1_5Loop:
        lda a:Menu_Text_Stage1_5, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #8
        bcc @WriteStage1_5Loop

        ; --- ESCREVE "FASE 2" NA LINHA 16, COLUNA 13 ($520D) ---
        ldx #$520D
        stx VMADDL
        ldy #0
@WriteStage2Loop:
        lda a:Menu_Text_Stage2, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage2Loop

        ; --- ESCREVE "FASE 2 5" NA LINHA 18, COLUNA 12 ($524C) ---
        ldx #$524C
        stx VMADDL
        ldy #0
@WriteStage2_5Loop:
        lda a:Menu_Text_Stage2_5, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #8
        bcc @WriteStage2_5Loop


        ; --- ESCREVE "FASE 3" NA LINHA 20, COLUNA 13 ($528D) ---
        ldx #$528D
        stx VMADDL
        ldy #0
@WriteStage3Loop:
        lda a:Menu_Text_Stage3, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage3Loop


        ; --- ESCREVE "FASE 4" NA LINHA 22, COLUNA 13 ($52CD) ---
        ldx #$52CD
        stx VMADDL
        ldy #0
@WriteStage4Loop:
        lda a:Menu_Text_Stage4, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage4Loop


        ; --- ATIVA APENAS OBJ ($10) + BG3 ($04) = $14 NO MENU ---
        lda #$14
        sta TM

        lda #$0F                        ; Liga a tela com brilho máximo
        sta INIDISP
        plp
        rts
.endproc

; =============================================================================
;   UpdateMenu
;   Lê D-Pad (Up/Down) e Start para seleção de fase e desenha cursor na OAM
; =============================================================================
.proc UpdateMenu
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ; --- 1. ALTERNA ENTRE 0..4 (TUTORIAL, FASE 1, 1.5, 2, 2.5) ---
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #DOWN_BUTTON
        bne @MenuNextOption

        lda JOYTRIGGER1
        bit #UP_BUTTON
        bne @MenuPrevOption
        bra @CheckStartMenu

@MenuNextOption:
        sep #$20
        .a8
        inc Current_Stage
        lda Current_Stage
        cmp #7
        bcc @DrawMenuCursor
        stz Current_Stage
        bra @DrawMenuCursor

@MenuPrevOption:
        sep #$20
        .a8
        lda Current_Stage
        bne @DecStage
        lda #6
        sta Current_Stage
        bra @DrawMenuCursor
@DecStage:
        dec Current_Stage
        bra @DrawMenuCursor


@CheckStartMenu:
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #START_BUTTON
        sep #$20
        .a8
        beq @DrawMenuCursor

        ; --- APERTOU START: REINICIALIZA A FASE COM NMI DESLIGADO ---
        lda #$80                        ; Forced Blank
        sta INIDISP
        stz NMITIMEN                    ; Desliga NMI durante carga de VRAM/CGRAM

        ; Se escolheu a opção 4 (FASE 2.5), entra direto na Arena 2.5!
        lda Current_Stage
        cmp #4
        bne @CheckStage3Menu

        lda #STAGE_2
        sta Current_Stage
        jsr InitDemo
        lda #GAME_STATE_BOSS_TRANSITION
        sta Game_State
        plp
        rts

@CheckStage3Menu:
        ; Se escolheu a opção 5 (FASE 3), seta Current_Stage = STAGE_3 (#4)
        lda Current_Stage
        cmp #5
        bne @CheckStage4Menu
        lda #STAGE_3
        sta Current_Stage
        bra @StartNormalStage

@CheckStage4Menu:
        ; Se escolheu a opção 6 (FASE 4), seta Current_Stage = STAGE_4 (#5)
        lda Current_Stage
        cmp #6
        bne @StartNormalStage
        lda #STAGE_4
        sta Current_Stage

@StartNormalStage:



        lda #GAME_STATE_PLAYING
        sta Game_State
        jsr InitDemo                    ; InitDemo religa INIDISP e NMITIMEN

        lda #1
        sta HUD_Dirty_Flag              ; Pede ao próximo NMI para desenhar o HUD
        plp
        rts


        ; --- 2. DESENHA O CURSOR (CABEÇA DO BIGHERO) NA OAM ---
@DrawMenuCursor:
        rep #$20
        .a16
        lda Current_Stage
        and #$00FF
        tay
        sep #$20
        .a8

        lda a:Menu_Cursor_Y_Table, y    ; Leitura 24-bit segura (ignora DBR!)
        sta z:DP_TEMP_00

        ldx #0                          ; Ponteiro OAM = 0

        ; Metade esquerda da cabeça do BigHero (Tile $00, X = 68)
        lda #68
        sta OAMMIRROR, x
        inx
        lda z:DP_TEMP_00
        sta OAMMIRROR, x
        inx
        lda #$00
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
        lda #$02
        sta OAMMIRROR, x
        inx
        lda #$30
        sta OAMMIRROR, x
        inx

        ; Esconde o restante dos 128 sprites da OAM
        jsr HideUnusedOAMSlots

        plp
        rts
.endproc


; =============================================================================
;   UpdateBG3HUD
;   Executado dentro do NMI (V-Blank) para atualizar barras de HP e Game Over
; =============================================================================
.proc UpdateBG3HUD
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Game_State
        cmp #GAME_STATE_PLAYING
        bne @SkipHUDUpdate

        lda HUD_Dirty_Flag
        bne @RunUpdate

@SkipHUDUpdate:
        plp
        rts

@RunUpdate:
        stz HUD_Dirty_Flag
        lda #$80
        sta VMAINC

        ; =====================================================================
        ; 1. LADO ESQUERDO: TEXTO "BOY " + BARRA DE VIDA DO HERÓI (8 blocos)
        ; =====================================================================
        ldx #$5045                      ; Linha 2, Coluna 5 do Tilemap BG3
        stx VMADDL

        lda #CHR_B
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        lda #CHR_O
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        lda #CHR_Y
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        lda #CHR_SPACE                  ; Space ($00)
        sta VMDATAL
        lda #$2C
        sta VMDATAH


        ldx #$5065                      ; Linha 3, Coluna 5 do Tilemap BG3
        stx VMADDL

        ldy #0                          ; Contador de 0 a 7 (Max_HP = 8)
@HeroBarLoop:
        tya
        cmp BigHero + BigHeroStruct::HP
        bcc @HeroFullBlock
        lda #TILE_BAR_EMPTY             ; Bloco Vazio
        bra @WriteHeroBlock
@HeroFullBlock:
        lda #TILE_BAR_FULL              ; Bloco Cheio
@WriteHeroBlock:
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        iny
        cpy #8
        bcc @HeroBarLoop


        ; --- RODAPÉ: MEDIDOR "TECHNO PARTY" (11 letras + 1 espaço, Linha 26) ---
        LDA Current_Stage
        cmp #STAGE_3
        beq @SkipSuperPartyHUD

        ldx #$5342                      ; Linha 26, Coluna 2
        stx VMADDL

        ldy #0                          ; Índice na string (0..11)
        stz z:DP_TEMP_00                ; Conta apenas as letras reais (0..10)
@HeroSuperPartyLoop:
        lda a:Super_Party_Text, y
        sta VMDATAL
        beq @WriteSuperSpace            ; Se for CHR_SPACE ($00), não consome carga!

        lda z:DP_TEMP_00
        cmp BigHero + BigHeroStruct::Super_Meter
        bcc @LetterCollected

        ; Ainda não coletou esta letra -> Amarelo padrão ($2C)
        lda #$2C
        bra @StoreLetterAttr

@LetterCollected:
        ; Letra já coletada -> Vermelho ($24)
        lda #$24

@StoreLetterAttr:
        sta VMDATAH
        inc z:DP_TEMP_00                ; Avança contador de letras (0..10)
        bra @NextPartyChar

@WriteSuperSpace:
        lda #$2C
        sta VMDATAH

@NextPartyChar:
        iny
        cpy #12                         ; Total de 12 caracteres ("TECHNO PARTY")
        bcc @HeroSuperPartyLoop

@SkipSuperPartyHUD:


        ; =====================================================================
        ; 2. LADO DIREITO: NOME E BARRA DO ÚLTIMO INIMIGO ATINGIDO
        ; =====================================================================
        rep #$20
        .a16
        lda HUD_Last_Enemy_Ptr
        cmp #$FFFF
        bne @HasEnemyTarget
        jmp @ClearEnemyHUD

@HasEnemyTarget:
        tay                             ; Y = Ponteiro para MeleeCrabStruct
        sep #$20
        .a8

        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DEAD
        bne @EnemyStillAlive
        jmp @ClearEnemyHUD8

@EnemyStillAlive:
        ; Salva HP do inimigo antes de reutilizar o registrador Y
        lda a:MeleeCrabStruct::HP, y
        sta z:DP_TEMP_00

        ; Calcula índice na tabela Enemy_HUD_Names (Enemy_Type * 5)
        lda a:MeleeCrabStruct::Enemy_Type, y
        sta z:DP_TEMP_01
        asl
        asl                             ; Enemy_Type * 4
        clc
        adc z:DP_TEMP_01                ; Enemy_Type * 5
        rep #$20
        .a16
        and #$00FF                      ; Zera o byte alto (B) antes de TAY!
        tay
        sep #$20
        .a8

        ; Linha 2, Coluna 20 do Tilemap BG3 ($5054)
        ldx #$5054
        stx VMADDL

        ldx #0
@WriteEnemyNameLoop:
        lda a:Enemy_HUD_Names, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        inx
        cpx #5
        bcc @WriteEnemyNameLoop

        ; Linha 3, Coluna 20 ($5074) -> Barra de HP do inimigo (6 blocos)
        ldx #$5074
        stx VMADDL

        ldy #0
@EnemyBarLoop:
        tya
        cmp z:DP_TEMP_00
        bcc @EnemyFullBlock
        lda #TILE_BAR_EMPTY             ; Bloco Vazio
        bra @WriteEnemyBlock
@EnemyFullBlock:
        lda #TILE_BAR_FULL              ; Bloco Cheio
@WriteEnemyBlock:
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        iny
        cpy #6
        bcc @EnemyBarLoop
        bra @CheckGameOverText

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
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @ClearLine1

        ldx #$5074
        stx VMADDL
        ldy #0
@ClearLine2:
        stz VMDATAL
        lda #$2C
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
        ; Linha superior da faixa preta (Linha 13, Colunas 9..22)
        ldx #$51A9
        stx VMADDL
        lda #TILE_SOLID_BLK
        ldy #14
        jsr WriteBG3RepeatTile

        ; Linha central com "GAME OVER" (Linha 14, Colunas 9..22)
        ldx #$51C9
        stx VMADDL
        ldy #0
@CenterGameOverRow:
        lda a:GameOver_Banner_Row, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #14
        bcc @CenterGameOverRow

        ; Linha inferior da faixa preta (Linha 15, Colunas 9..22)
        ldx #$51E9
        stx VMADDL
        lda #TILE_SOLID_BLK
        ldy #14
        jsr WriteBG3RepeatTile

@EndUpdateHUD:
        plp
        rts
.endproc

; Helper interno: escreve o tile em A repetido Y vezes com atributo $2C
.proc WriteBG3RepeatTile
        sta z:DP_TEMP_00
@Loop:
        lda z:DP_TEMP_00
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        dey
        bne @Loop
        rts
.endproc


; =============================================================================
;   UpdateGoSignAnim
;   Desenha retrato 64x64 (Britney $20 ou Chefe $88) e legendas no BG3
; =============================================================================
.proc UpdateGoSignAnim
        php
        sep #$20
        rep #$10
        .a8
        .i16

        LDA Game_State
        cmp #GAME_STATE_PLAYING
        beq @Continue
        cmp #GAME_STATE_BOSS_VICTORY
        beq @KeepVictoryBritney
        jmp @Exit

@KeepVictoryBritney:
        lda #$FF
        sta Go_Sign_Timer
        bra @DrawBaseBritney

@Continue:
        lda Go_Sign_Timer
        bne @TickTimer

        ; Timer zerou: se ainda está visível, apaga uma última vez
        lda Go_Sign_Dirty
        bne @Continue2
        JMP @Exit
        
@Continue2:       
        stz Go_Sign_Dirty
        lda #$00                        ; Flag $00 = apagar
        bra @RenderGrid

@TickTimer:
        dec Go_Sign_Timer
        bne @DrawBaseBritney
        lda #1
        sta Go_Sign_Dirty

@DrawBaseBritney:
        ; Escolhe base de tiles:
        ; - Se estiver na vitória, sempre usa Britney ($20)
        lda Game_State
        cmp #GAME_STATE_BOSS_VICTORY
        beq @UseBritneyBase

        lda Boss_Arena_Active
        beq @UseBritneyBase

        ; Se estiver na Arena 2.5 (STAGE_2), desenha retrato 32x64 centralizado (Col 23..26, Row 5..12)
        lda Current_Stage
        cmp #STAGE_2
        bne @UseStage1BossBase
        jmp @RenderStage2BossPortrait

@UseStage1BossBase:
        lda #BOSS_GO_TILE_BASE          ; $88 (64x64)
        bra @RenderGrid
@UseBritneyBase:
        lda #GO_TILE_BASE               ; $20 (64x64)


@RenderGrid:
        sta z:DP_TEMP_00
        lda #$80
        sta VMAINC

        rep #$20
        .a16
        lda #($5000 + (GO_BG3_ROW * 32) + GO_BG3_COL)
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ldy #0                          ; 8 linhas (0..7)
@RowLoop:
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        sta VMADDL
        clc
        adc #32                         ; Próxima linha do tilemap BG3
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        lda z:DP_TEMP_00
        beq @ClearRow

        sta z:DP_TEMP_01
        LDX #0                          ; 8 colunas (0..7)
        
@ColLoop:
        lda z:DP_TEMP_01
        sta VMDATAL
        lda #GO_BG3_ATTR
        sta VMDATAH
        inc z:DP_TEMP_01
        inx
        cpx #8
        bcc @ColLoop

        ; Próxima linha da folha YY-CHR (+16 tiles)
        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00
        bra @NextRow

@ClearRow:
        ldx #0
@ClearColLoop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        inx
        cpx #8
        bcc @ClearColLoop

@NextRow:
        iny
        cpy #8
        bcc @RowLoop

        ; =====================================================================
        ; ANIMAÇÃO ECONÔMICA: ALTERNA SOMENTE O TILE $63 <-> $2C NA BRITNEY
        ; =====================================================================
        lda Go_Sign_Timer
        bne @Continue3
        jmp @ClearQuoteText             ; Se timer zerou, o grid já foi apagado acima

@Continue3:
        lda Boss_Arena_Active
        beq @Continue4
        jmp @CheckWhichQuote            ; Não pisca o tile $63/$2C da Britney sobre a arte $88 do Chefe!

@Continue4:
        ; Endereço VRAM do tile que pisca (Linha 4, Coluna 3 dentro da Britney 8x8):
        ldx #($5000 + ((GO_BG3_ROW + 4) * 32) + (GO_BG3_COL + 3))
        stx VMADDL

        lda FrameCounter
        and #GO_ANIM_MASK
        beq @UseBlinkTile1
        lda #$2C                        ; Tile 2 da animação ($2C)
        bra @WriteAnimTile
@UseBlinkTile1:
        lda #$63                        ; Tile 1 da animação ($63)
@WriteAnimTile:
        sta VMDATAL
        lda #GO_BG3_ATTR
        STA VMDATAH
        

        ; =====================================================================
        ; DESENHA OU APAGA AS 2 LINHAS DE TEXTO DA LEGENDA
        ; =====================================================================
        lda z:DP_TEMP_00                ; Se $00, está apagando o aviso
        bne @CheckWhichQuote
        jmp @ClearQuoteText
@RenderStage2BossPortrait:
        lda #$80
        sta VMAINC

        ; Limpa toda a área 8x8 (Col 23..30, Row 5..12) e desenha o retrato 32x64 nas 4 primeiras colunas (Col 23..26)
        ; Assim não sobra lixo da Britney nas colunas 27..30 e tudo fica alinhado às colunas 23..26, linhas 5..12!
        lda #BOSS2_GO_TILE_BASE         ; $A0
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda #($5000 + (GO_BG3_ROW * 32) + GO_BG3_COL)
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ldy #0                          ; 8 linhas (Row 5..12)
@S2RowLoop:
        rep #$20
        .a16
        lda z:DP_TEMP_06_WORD
        sta VMADDL
        clc
        adc #32
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ; Colunas 0..3 (Col 23..26): 4 tiles de largura do retrato 32x64
        lda z:DP_TEMP_00
        sta z:DP_TEMP_01
        ldx #0
@S2PortraitColLoop:
        lda z:DP_TEMP_01
        sta VMDATAL
        lda #GO_BG3_ATTR
        sta VMDATAH
        inc z:DP_TEMP_01
        inx
        cpx #4
        bcc @S2PortraitColLoop

        ; Colunas 4..7 (Col 27..30): limpa com tile transparente ($00) para não sobrar lixo da Britney
        ldx #0
@S2ClearRightColLoop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        inx
        cpx #4
        bcc @S2ClearRightColLoop

        ; Próxima linha de tiles no HUDBG3.CHR:
        ; Linhas 0..5 avançam +$10 ($A0 -> $B0 -> $C0 -> $D0 -> $E0 -> $F0)
        ; Linha 6 salta para $E4 e Linha 7 avança +$10 para $F4
        iny
        cpy #6
        beq @S2JumpToE4
        cpy #8
        bcs @S2PortraitDone

        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00
        bra @S2RowLoop

@S2JumpToE4:
        lda #$E4
        sta z:DP_TEMP_00
        bra @S2RowLoop

@S2PortraitDone:
        jmp @CheckWhichQuote


@CheckWhichQuote:
        ; Busca ponteiros das 2 linhas na Britney_Quotes_Table (Go_Quote_Mode * 4)
        rep #$20
        .a16
        lda Go_Quote_Mode
        and #$00FF
        asl
        asl
        tax
        lda a:Britney_Quotes_Table, x
        sta z:DP_TEMP_06_WORD           ; Ponteiro Linha 1
        lda a:Britney_Quotes_Table + 2, x
        pha                             ; Salva Ponteiro Linha 2 na pilha
        sep #$20
        .a8

        ; --- Escreve Linha 1 (13 tiles) ---
        ldx #($5000 + (GO_TEXT_ROW1 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@WriteQuote1Loop:
        lda (DP_TEMP_06_WORD), y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #13
        bcc @WriteQuote1Loop

        ; --- Escreve Linha 2 (13 tiles) ---
        rep #$20
        .a16
        pla
        sta z:DP_TEMP_06_WORD
        sep #$20
        .a8

        ldx #($5000 + (GO_TEXT_ROW2 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@WriteQuote2Loop:
        lda (DP_TEMP_06_WORD), y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #13
        bcc @WriteQuote2Loop
        bra @Exit

@ClearQuoteText:
        ; --- Apaga Linha 1 (13 tiles) ---
        ldx #($5000 + (GO_TEXT_ROW1 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@ClearQuote1Loop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #13
        bcc @ClearQuote1Loop

        ; --- Apaga Linha 2 (13 tiles a partir de GO_TEXT_COL1) ---
        ldx #($5000 + (GO_TEXT_ROW2 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@ClearQuote2Loop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #13
        bcc @ClearQuote2Loop


@Exit:
        plp
        rts
.endproc



; =============================================================================
;   UpdateTechnoText
;   Escreve "TECHNO" no centro do BG3 enquanto Rave_Mode_Active = 1
;   e apaga automaticamente quando Rave_Mode_Active = 0
; =============================================================================
.proc UpdateTechnoText
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Game_State
        cmp #GAME_STATE_PLAYING
        beq @Continue
        jmp @Done
@Continue:
        lda Rave_Mode_Active
        beq @CheckClear

        ; Rave ativa: se ainda não desenhou, escreve "TECHNO" 16x16 em vermelho
        lda Techno_Text_Drawn
        bne @Done

        lda #1
        sta Techno_Text_Drawn

        lda #$80
        sta VMAINC

        ; --- Linha Superior (12 tiles) ---
        ldx #TECHNO_ROW1_ADDR
        stx VMADDL
        ldy #0
@WriteTopLoop:
        lda a:Techno_Top_Tiles, y
        sta VMDATAL
        lda #$24                        ; Sub-paleta 1 do BG3 (Vermelho com contorno preto!)
        sta VMDATAH
        iny
        cpy #12
        bcc @WriteTopLoop

        ; --- Linha Inferior (12 tiles) ---
        ldx #TECHNO_ROW2_ADDR
        stx VMADDL
        ldy #0
@WriteBotLoop:
        lda a:Techno_Bot_Tiles, y
        sta VMDATAL
        lda #$24                        ; Sub-paleta 1 do BG3 (Vermelho com contorno preto!)
        sta VMDATAH
        iny
        cpy #12
        bcc @WriteBotLoop
        bra @Done

@CheckClear:
        ; Rave desligou: apaga as 2 linhas de 12 tiles
        lda Techno_Text_Drawn
        beq @Done

        stz Techno_Text_Drawn

        lda #$80
        sta VMAINC

        ldx #TECHNO_ROW1_ADDR
        stx VMADDL
        ldy #0
@ClearTopLoop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #12
        bcc @ClearTopLoop

        ldx #TECHNO_ROW2_ADDR
        stx VMADDL
        ldy #0
@ClearBotLoop:
        stz VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #12
        bcc @ClearBotLoop

@Done:
        plp
        rts
.endproc


; =============================================================================
;   DrawBossVictorySummary (Executar em Forced Blank ou NMI antes da tela)
;   Desenha resumo da Fase 1.5 no lado esquerdo do BG3 (Col 2..17)
; =============================================================================
.proc DrawBossVictorySummary
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda #$80
        sta VMAINC

        ; --- Linha 8, Col 3 ($5103): "STAGE CLEAR!" (12 chars) ---
        ldx #$5103
        stx VMADDL
        ldy #0
@LoopClear:
        lda a:Victory_Lbl_Clear, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #12
        bcc @LoopClear

        ; --- Linha 10, Col 2 ($5142): "TIME  MM SS" ---
        ldx #$5142
        stx VMADDL
        ldy #0
@LoopTimeLbl:
        lda a:Victory_Lbl_Time, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @LoopTimeLbl

        lda Stage_Timer_Min
        jsr WriteBG3Dec2
        lda #CHR_SPACE                  ; Separador entre MM e SS (fonte nao tem ':')
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        lda Stage_Timer_Sec
        jsr WriteBG3Dec2

        ; --- Linha 12, Col 2 ($5182): "HITS  XX YY" ---
        ldx #$5182
        stx VMADDL
        ldy #0
@LoopHitsLbl:
        lda a:Victory_Lbl_Hits, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @LoopHitsLbl

        lda Stage_Attacks_Landed
        jsr WriteBG3Dec2
        lda #CHR_SPACE
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        lda Stage_Attacks_Total
        jsr WriteBG3Dec2

        ; --- Linha 14, Col 2 ($51C2): "RATIO ZZ % " ---
        ldx #$51C2
        stx VMADDL
        ldy #0
@LoopRatioLbl:
        lda a:Victory_Lbl_Ratio, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @LoopRatioLbl

        ; Calcula (Landed * 100) / Total via hardware (se Total == 0 -> 100%)
        rep #$20
        .a16
        lda Stage_Attacks_Total
        beq @Ratio100
        sta z:DP_TEMP_02                ; Divisor (Total)
        sep #$20
        .a8
        lda Stage_Attacks_Landed
        sta WRMPYA
        lda #100
        sta WRMPYB
        nop
        nop
        nop
        nop
        rep #$20
        .a16
        lda RDMPYL
        sta WRDIVL
        sep #$20
        .a8
        lda z:DP_TEMP_02
        sta WRDIVB
        nop
        nop
        nop
        nop
        nop
        nop
        nop
        nop
        lda RDDIVL
        cmp #100
        bcc @WriteRatioVal
@Ratio100:
        sep #$20
        .a8
        lda #99                         ; Mostra ate 99 PCT em 2 digitos
@WriteRatioVal:
        jsr WriteBG3Dec2
        ldy #0
@LoopPctLbl:
        lda a:Victory_Lbl_Pct, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #4
        bcc @LoopPctLbl

        ; --- Linha 16, Col 2 ($5202): "DAMAGE XX" ---
        ldx #$5202
        stx VMADDL
        ldy #0
@LoopDmgLbl:
        lda a:Victory_Lbl_Dmg, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #6
        bcc @LoopDmgLbl

        lda #CHR_SPACE
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        lda Stage_Damage_Taken
        jsr WriteBG3Dec2

        ; --- Linha 19, Col 3 ($5263): "PRESS START" (11 chars) ---
        ldx #$5263
        stx VMADDL
        ldy #0
@LoopStartLbl:
        lda a:Victory_Lbl_Start, y
        sta VMDATAL
        lda #$2C
        sta VMDATAH
        iny
        cpy #11
        bcc @LoopStartLbl

        plp
        rts
.endproc

; Helper: Escreve valor em A (0..99) como 2 digitos decimais na VRAM BG3 atual
.proc WriteBG3Dec2
        .a8
        cmp #100
        bcc @Ok
        lda #99
@Ok:
        sta WRDIVL
        stz WRDIVH
        lda #10
        sta WRDIVB
        nop
        nop
        nop
        nop
        nop
        nop
        nop
        nop
        ; --- Dezena ---
        lda RDDIVL                      ; Dezenas (0..9)
        cmp #8
        bcc @TensBelow8
        clc
        adc #$50                        ; 8 + $50 = $58 | 9 + $50 = $59
        bra @WriteTens
@TensBelow8:
        clc
        adc #$48                        ; 0..7 + $48 = $48..$4F
@WriteTens:
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        ; --- Unidade ---
        lda RDMPYL                      ; Unidades (0..9)
        cmp #8
        bcc @OnesBelow8
        clc
        adc #$50                        ; 8 + $50 = $58 | 9 + $50 = $59
        bra @WriteOnes
@OnesBelow8:
        clc
        adc #$48                        ; 0..7 + $48 = $48..$4F
@WriteOnes:
        sta VMDATAL
        lda #$2C
        sta VMDATAH

        rts
.endproc