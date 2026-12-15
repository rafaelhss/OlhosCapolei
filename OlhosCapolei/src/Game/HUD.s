;----- Exports -----------------------------------------------------------------
.export     InitMenuScreen
.export     UpdateMenu
.export     UpdateBG3HUD
.export     DrawHUDPortraits
.export     ClearBG3Tilemap
.export     DrawHUDCollectibles
.export UpdateTechnoText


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
.import FrameCounter, Go_Sign_Timer, Go_Sign_Dirty
.import Camera_Lock_X
.import Super_Flash_Timer
.import Rave_Mode_Active
.import Techno_Text_Drawn

.import Go_Quote_Mode



;----- Includes ----------------------------------------------------------------
.include    "GameConstants.inc"
.include    "MemoryMapWRAM.inc"
.include    "Registers.inc"

.segment "RODATA"

; --- CONFIGURAÇÃO DO AVISO "GO GO GO!" (64x64 no BG3) ---
GO_BG3_COL      = 23            ; Posição X (0..24) -> 23 * 8 = 184px (canto direito)
GO_BG3_ROW      = 5             ; Posição Y (0..20) -> 5 * 8  = 40px (levemente superior)
GO_ANIM_MASK    = $08           ; Velocidade da animação ($08 = troca a cada 8 frames; $10 = 16 frames)
;GO_TILE_BASE    = $18           ; Tile inicial do britney.chr na VRAM ($60C0)
GO_TILE_BASE    = $1C           ; Deslocado +4 tiles por causa de L, T, N, P ($18..$1B)


GO_BG3_ATTR     = $28           ; Prioridade 1 + Sub-paleta 2 do BG3

GO_TEXT_ROW1    = GO_BG3_ROW + 8        ; Linha imediatamente abaixo da Britney
GO_TEXT_COL1    = GO_BG3_COL - 4        ; 13 caracteres
GO_TEXT_ROW2    = GO_BG3_ROW + 9        ; Segunda linha do texto
GO_TEXT_COL2    = GO_BG3_COL + 1        ; 6 caracteres

; Linha 1: '"GIMME, GIMME' (13 tiles)
; Tiles: '"'=$17, 'G'=$0D, 'I'=$14, 'M'=$0E, 'E'=$04, ','=$15, ' '=$00
Go_Quote_Line1:
        .byte $17, $0D, $14, $0E, $0E, $04, $15, $00, $0D, $14, $0E, $0E, $04

; Linha 2: 'MORE!"' (6 tiles)
; Tiles: 'M'=$0E, 'O'=$06, 'R'=$05, 'E'=$04, '!'=$16, '"'=$17
Go_Quote_Line2:
        .byte $0E, $06, $05, $04, $16, $17


; --- Constantes dos 9 Slots de Colecionáveis abaixo do Life do BOY ---
HUD_COLL_START_X    = 16        ; Alinhado com a cabeça do BOY no HUD (X = 16)
HUD_COLL_START_Y    = 42        ; Logo abaixo da barra de vida do BOY
HUD_COLL_TILE_ID    = $86       ; Tile 86 (16x16)
HUD_COLL_ATTR       = $30       ; Página 0, Paleta 0, Prioridade 3

; Tabela de nomes dos inimigos no BG3 (5 tiles cada, $00 = espaço transparente)
; Tiles: A=$08, B=$09, D=$0B, E=$04, G=$07, N=$06, P=$03, R=$05, V=$0A
Enemy_HUD_Names:
        .byte $0A, $08, $0B, $04, $05   ; 0: ENEMY_TYPE_VADER  ("VADER")
        .byte $05, $08, $03, $08, $00   ; 1: ENEMY_TYPE_RAPA   ("RAPA ")
        .byte $0B, $04, $06, $07, $00   ; 2: ENEMY_TYPE_DENGUE ("DENG ")
        .byte $03, $04, $06, $06, $0C   ; 3: ENEMY_TYPE_PENNY  ("PENNY")

; Tabela de tiles da cabeça dos inimigos na OAM (2 tiles 16x16 por tipo)
Enemy_HUD_Portraits:
        .byte $02, $04                  ; 0: ENEMY_TYPE_VADER
        .byte $E2, $E4                  ; 1: ENEMY_TYPE_RAPA
        .byte $06, $08                  ; 2: ENEMY_TYPE_DENGUE
        .byte $48, $4A                  ; 3: ENEMY_TYPE_PENNY


; Strings do Menu ("FASE 1" e "FASE 2", 6 tiles cada)
Menu_Text_Stage1:
        .byte $10, $08, $11, $04, $00, $12      ; "FASE 1"
Menu_Text_Stage2:
        .byte $10, $08, $11, $04, $00, $13      ; "FASE 2"


; --- TEXTO "TECHNO" 16x16 (12x2 TILES) NO CENTRO DA TELA ---
TECHNO_ROW1_ADDR = $51EA        ; Linha 15, Coluna 10 ($5000 + 15*32 + 10)
TECHNO_ROW2_ADDR = $520A        ; Linha 16, Coluna 10 ($5000 + 16*32 + 10)


Techno_Top_Tiles:
        .byte $E0, $E1, $E4, $E5, $E8, $E9, $EC, $ED, $F0, $F1, $F4, $F5
Techno_Bot_Tiles:
        .byte $E2, $E3, $E6, $E7, $EA, $EB, $EE, $EF, $F2, $F3, $F6, $F7


; Linha 1B: '"LET'S HAVE A ' (13 tiles)
; Tiles: '"'=$17, 'L'=$18, 'E'=$04, 'T'=$19, '''=$17, 'S'=$11, ' '=$00, 'H'=$03, 'A'=$08, 'V'=$0A, 'E'=$04, ' '=$00, 'A'=$08
Techno_Quote_Line1:
        .byte $17, $18, $04, $19, $17, $11, $00, $03, $08, $0A, $04, $00, $08

; Linha 2B: 'TECHNO PARTY!"' (13 tiles - começa na coluna GO_BG3_COL - 4 para caber certinho!)
; Tiles: 'T'=$19, 'E'=$04, 'C'=$07, 'H'=$03, 'N'=$1A, 'O'=$06, ' '=$00, 'P'=$1B, 'A'=$08, 'R'=$05, 'T'=$19, 'Y'=$0C, '!'=$16
Techno_Quote_Line2:
        .byte $19, $04, $07, $03, $1A, $06, $00, $1B, $08, $05, $19, $0C, $16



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
        sep #$20
        rep #$10
        .a8
        .i16

        stz Mosaic_Level
        stz Mosaic_Timer
        stz MOSAIC                      ; Desliga o mosaico ($2106 = $00)

        lda #$80                        ; Forced Blank (desliga a tela para mexer na VRAM/CGRAM)
        sta INIDISP

        ; --- LIMPA O TILEMAP DO BG3 ($5000 a $53FF) ---
        jsr ClearBG3Tilemap

        ; Reseta flags de Game Over, Slow-Mo e HUD
        stz GameOver_Shown
        stz SlowMo_Counter
        stz HUD_Dirty_Flag
        stz Current_Stage
        stz Super_Flash_Timer
        stz BigHero + BigHeroStruct::Super_Meter

        stz Go_Sign_Timer
        stz Go_Sign_Dirty

        rep #$20
        .a16
        lda #$FFFF
        sta Camera_Lock_X
        sep #$20
        .a8

        rep #$20
        .a16
        lda #$FFFF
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

        ; --- ESCREVE "FASE 1" NA LINHA 12, COLUNA 13 ($518D) ---
        ldx #$518D
        stx VMADDL
        ldy #0
@WriteStage1Loop:
        lda a:Menu_Text_Stage1, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage1Loop

        ; --- ESCREVE "FASE 2" NA LINHA 15, COLUNA 13 ($51ED) ---
        ldx #$51ED
        stx VMADDL
        ldy #0
@WriteStage2Loop:
        lda a:Menu_Text_Stage2, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteStage2Loop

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

        ; --- 1. ALTERNA ENTRE FASE 1 (0) E FASE 2 (1) ---
        rep #$20
        .a16
        lda JOYTRIGGER1
        bit #(UP_BUTTON | DOWN_BUTTON)
        beq @CheckStartMenu
        sep #$20
        .a8
        lda Current_Stage
        eor #$01
        sta Current_Stage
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

        lda #GAME_STATE_PLAYING
        sta Game_State
        jsr InitDemo                    ; InitDemo religa INIDISP e NMITIMEN

        lda #1
        sta HUD_Dirty_Flag              ; Pede ao próximo NMI para desenhar o HUD
        plp
        rts

        ; --- 2. DESENHA O CURSOR (CABEÇA DO BIGHERO) NA OAM ---
@DrawMenuCursor:
        sep #$20
        .a8
        ldx #0                          ; Ponteiro OAM = 0

        ; FASE 1 -> Y = 92 | FASE 2 -> Y = 116
        lda Current_Stage
        beq @CursorFase1
        lda #116
        bra @SetCursorY
@CursorFase1:
        lda #92
@SetCursorY:
        sta z:DP_TEMP_00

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
@HideMenuUnusedOAM:
        cpx #512
        bcs @DoneMenu
        inx
        lda #$E0
        sta OAMMIRROR, x
        inx
        inx
        inx
        bra @HideMenuUnusedOAM

@DoneMenu:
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

        lda #$09                        ; 'B'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        lda #$06                        ; 'O'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        lda #$0C                        ; 'Y'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        stz VMDATAL                     ; ' '
        lda #$20
        sta VMDATAH

        ldx #$5065                      ; Linha 3, Coluna 5 do Tilemap BG3
        stx VMADDL

        ldy #0                          ; Contador de 0 a 7 (Max_HP = 8)
@HeroBarLoop:
        tya
        cmp BigHero + BigHeroStruct::HP
        bcc @HeroFullBlock
        lda #$02                        ; Tile $02 = Bloco Vazio
        bra @WriteHeroBlock
@HeroFullBlock:
        lda #$01                        ; Tile $01 = Bloco Cheio
@WriteHeroBlock:
        sta VMDATAL
        lda #$20
        sta VMDATAH

        iny
        cpy #8
        bcc @HeroBarLoop


        ; --- RODAPÉ: RÓTULO "SP" + BARRA DE SUPER DO HERÓI (Linha 26) ---
        ldx #$5342                      ; Linha 26, Coluna 2
        stx VMADDL

        lda #$11                        ; 'S'
        sta VMDATAL
        lda #$24                        ; Paleta 1 da BG3
        sta VMDATAH

        lda #$03                        ; 'P'
        sta VMDATAL
        lda #$24
        sta VMDATAH

        ldx #$5345                      ; Linha 26, Coluna 5 (alinhado com barra BOY)
        stx VMADDL

        ldy #0
@HeroSuperBarLoop:
        tya
        cmp BigHero + BigHeroStruct::Super_Meter
        bcc @SuperFullBlock
        lda #$02                        ; Tile $02 = Bloco Vazio
        bra @WriteSuperBlock
@SuperFullBlock:
        lda #$01                        ; Tile $01 = Bloco Cheio
@WriteSuperBlock:
        sta VMDATAL
        lda #$24                        ; Paleta 1 da BG3 (dourado/ciano para destacar do HP!)
        sta VMDATAH

        iny
        cpy #HERO_SUPER_MAX
        bcc @HeroSuperBarLoop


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
        lda #$20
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
        lda #$02                        ; Bloco Vazio
        bra @WriteEnemyBlock
@EnemyFullBlock:
        lda #$01                        ; Bloco Cheio
@WriteEnemyBlock:
        sta VMDATAL
        lda #$20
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
        lda #$20
        sta VMDATAH
        iny
        cpy #6
        bcc @ClearLine1

        ldx #$5074
        stx VMADDL
        ldy #0
@ClearLine2:
        stz VMDATAL
        lda #$20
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
        ldy #0
@TopBlackRow:
        lda #$0F                        ; Bloco preto sólido
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #14
        bcc @TopBlackRow

        ; Linha central com "GAME OVER" (Linha 14, Colunas 9..22)
        ldx #$51C9
        stx VMADDL

        ; 2 blocos pretos à esquerda
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; "GAME"
        lda #$0D                        ; 'G'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$08                        ; 'A'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0E                        ; 'M'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; Espaço preto no meio
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; "OVER"
        lda #$06                        ; 'O'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$0A                        ; 'V'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$04                        ; 'E'
        sta VMDATAL
        lda #$20
        sta VMDATAH
        lda #$05                        ; 'R'
        sta VMDATAL
        lda #$20
        sta VMDATAH

        ; 3 blocos pretos à direita
        ldy #0
@RightBlackPad:
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #3
        bcc @RightBlackPad

        ; Linha inferior da faixa preta (Linha 15, Colunas 9..22)
        ldx #$51E9
        stx VMADDL
        ldy #0
@BottomBlackRow:
        lda #$0F
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #14
        bcc @BottomBlackRow

@EndUpdateHUD:
        plp
        rts
.endproc

; =============================================================================
;   UpdateGoSignAnim
;   Alterna entre Frame 1 (00) e Frame 2 (08) da Britney (64x64) no BG3
; =============================================================================
.export UpdateGoSignAnim
.proc UpdateGoSignAnim
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Game_State
        cmp #GAME_STATE_PLAYING
        beq @Continue
        jmp @Exit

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
        bne @CheckAnimStep
        lda #1
        sta Go_Sign_Dirty

@CheckAnimStep:
        lda FrameCounter
        and #GO_ANIM_MASK
        beq @UseFrame1
        lda #(GO_TILE_BASE + $08)       ; Frame 2 (posição 08 do YY-CHR)
        bra @RenderGrid
@UseFrame1:
        lda #GO_TILE_BASE               ; Frame 1 (posição 00 do YY-CHR)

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
        ldx #0                          ; 8 colunas (0..7)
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
        lda #$20
        sta VMDATAH
        inx
        cpx #8
        bcc @ClearColLoop

@NextRow:
        iny
        cpy #8
        bcc @RowLoop

        ; =====================================================================
        ; DESENHA OU APAGA AS 2 LINHAS DE TEXTO (GIMME MORE ou TECHNO PARTY)
        ; =====================================================================
        lda z:DP_TEMP_00                ; Se $00, está apagando o aviso
        bne @CheckWhichQuote
        jmp @ClearQuoteText

@CheckWhichQuote:
        lda Go_Quote_Mode
        bne @DrawTechnoPartyQuote

        ; --- MODO 0: '"GIMME, GIMME' / 'MORE!"' ---
        ldx #($5000 + (GO_TEXT_ROW1 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@WriteQuote1Loop:
        lda a:Go_Quote_Line1, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #13
        bcc @WriteQuote1Loop

        ldx #($5000 + (GO_TEXT_ROW2 * 32) + GO_TEXT_COL2)
        stx VMADDL
        ldy #0
@WriteQuote2Loop:
        lda a:Go_Quote_Line2, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #6
        bcc @WriteQuote2Loop
        bra @Exit

@DrawTechnoPartyQuote:
        ; --- MODO 1: '"LET'S HAVE A ' / 'TECHNO PARTY!' ---
        ldx #($5000 + (GO_TEXT_ROW1 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@WriteTechno1Loop:
        lda a:Techno_Quote_Line1, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #13
        bcc @WriteTechno1Loop

        ldx #($5000 + (GO_TEXT_ROW2 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@WriteTechno2Loop:
        lda a:Techno_Quote_Line2, y
        sta VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #13
        bcc @WriteTechno2Loop
        bra @Exit

@ClearQuoteText:
        ; --- Apaga Linha 1 (13 tiles) ---
        ldx #($5000 + (GO_TEXT_ROW1 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@ClearQuote1Loop:
        stz VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #13
        bcc @ClearQuote1Loop

        ; --- Apaga Linha 2 (13 tiles a partir de GO_TEXT_COL1 cobre ambos os modos!) ---
        ldx #($5000 + (GO_TEXT_ROW2 * 32) + GO_TEXT_COL1)
        stx VMADDL
        ldy #0
@ClearQuote2Loop:
        stz VMDATAL
        lda #$20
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
        lda #$20
        sta VMDATAH
        iny
        cpy #12
        bcc @ClearTopLoop

        ldx #TECHNO_ROW2_ADDR
        stx VMADDL
        ldy #0
@ClearBotLoop:
        stz VMDATAL
        lda #$20
        sta VMDATAH
        iny
        cpy #12
        bcc @ClearBotLoop

@Done:
        plp
        rts
.endproc
