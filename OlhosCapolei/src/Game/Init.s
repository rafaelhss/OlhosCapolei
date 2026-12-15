; -----------------------------------------------------------------------------
;   File: Init.s (Versão Corrigida com Forçamento de Índices 16-bit)
;   Description: Holds subroutines to initialize the demo
; -----------------------------------------------------------------------------


;----- Export ------------------------------------------------------------------
.export     InitDemo
.export SetupDefaultMeleeStats
.export SetupPreSpawnMeleeStats
.export SetupWeaponStats
.export initBG

.export UpdateRaveBritneyVRAM
.export DrawRaveBritney
;-------------------------------------------------------------------------------


;----- Assembler Directives ----------------------------------------------------
.p816                           
.a8                             ; Travado em 8-bit acumulador
.i16                            ; Travado em 16-bit indexes
;-------------------------------------------------------------------------------

;----- Includes ----------------------------------------------------------------
.include "Assets.inc"
.include "GameConstants.inc"
.include "MemoryMapWRAM.inc"
.include "PPU.inc"
.INCLUDE "Registers.inc"
.INCLUDE "Stage.inc"

.INCLUDE "Audio.inc"
.INCLUDE "StomperCrab.inc"

.INCLUDE "Weapon2.inc"
.include "SpecialItems.inc"

;-------------------------------------------------------------------------------


.import  BigHero, PennyCrab, VaderCrab, WeaponA, WeaponB, WeaponC, WeaponD, WeaponE
.import DengueCrab, RapaNuiCrab
.import Bullet
.import Bullet2
.import InitRNG
.import Camera_X
.import Current_Stage
.import Stage_Scripts_Table
.import Stage2_Sky_Color
.import Stage_Script_Ptr
.import HUD_Dirty_Flag, HUD_Last_Enemy_Ptr
.import GameOver_Shown, SlowMo_Counter
.import  ClearBG3Tilemap

.import Rave_Mode_Active
.import Super_Rave_Timer
.import Techno_Text_Drawn


.import Weapon_Data_Table

.import ResetEnemyBullets
.import Britney_CHR, Britney_PAL
.import Camera_Lock_X, Go_Sign_Timer, Go_Sign_Dirty
.import Techno_Big_Tiles

.import BritneySnes_CHR, BritneySnes_PAL
.import Britney_VRAM_Loaded

.import Game_State

.segment "RODATA"

; =============================================================================
;   LAYOUT BRITNEY 64x128 (4x8 blocos de 16x16 -> Canto Inferior Esquerdo)
;   Metade Superior (Y = 96..144)  = Quadrante 0 ($00..$66)
;   Metade Inferior (Y = 160..208) = Quadrante 1 ($08..$6E)
; =============================================================================
Britney_Layout_64x128:
        ; Linha 0 (Y = 96) - Quadrante 0
        .byte  0,  96, $00, $32,  16,  96, $02, $32,  32,  96, $04, $32,  48,  96, $06, $32
        ; Linha 1 (Y = 112) - Quadrante 0
        .byte  0, 112, $20, $32,  16, 112, $22, $32,  32, 112, $24, $32,  48, 112, $26, $32
        ; Linha 2 (Y = 128) - Quadrante 0
        .byte  0, 128, $40, $32,  16, 128, $42, $32,  32, 128, $44, $32,  48, 128, $46, $32
        ; Linha 3 (Y = 144) - Quadrante 0
        .byte  0, 144, $60, $32,  16, 144, $62, $32,  32, 144, $64, $32,  48, 144, $66, $32
        ; Linha 4 (Y = 160) - Quadrante 1 (metade direita da folha superior)
        .byte  0, 160, $08, $32,  16, 160, $0A, $32,  32, 160, $0C, $32,  48, 160, $0E, $32
        ; Linha 5 (Y = 176) - Quadrante 1
        .byte  0, 176, $28, $32,  16, 176, $2A, $32,  32, 176, $2C, $32,  48, 176, $2E, $32
        ; Linha 6 (Y = 192) - Quadrante 1
        .byte  0, 192, $48, $32,  16, 192, $4A, $32,  32, 192, $4C, $32,  48, 192, $4E, $32
        ; Linha 7 (Y = 208) - Quadrante 1
        .byte  0, 208, $68, $32,  16, 208, $6A, $32,  32, 208, $6C, $32,  48, 208, $6E, $32




HUD_BG3_Tiles:
        ; Tile $00: Transparente
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        ; Tile $01: Bloco de Vida CHEIO
        .byte $7E,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$7E,$00,$00,$00
        ; Tile $02: Bloco de Vida VAZIO (Contorno)
        .byte $7E,$00,$81,$00,$81,$00,$81,$00,$81,$00,$81,$00,$7E,$00,$00,$00
        ; Tile $03: Letra 'H'
        .byte $66,$00,$66,$00,$66,$00,$7E,$00,$66,$00,$66,$00,$66,$00,$00,$00
        ; Tile $04: Letra 'E'
        .byte $7E,$00,$60,$00,$60,$00,$7C,$00,$60,$00,$60,$00,$7E,$00,$00,$00
        ; Tile $05: Letra 'R'
        .byte $7C,$00,$66,$00,$66,$00,$7C,$00,$6C,$00,$66,$00,$66,$00,$00,$00
        ; Tile $06: Letra 'O'
        .byte $3C,$00,$66,$00,$66,$00,$66,$00,$66,$00,$66,$00,$3C,$00,$00,$00
        ; Tile $07: Letra 'C'
        .byte $3C,$00,$66,$00,$60,$00,$60,$00,$60,$00,$66,$00,$3C,$00,$00,$00
        ; Tile $08: Letra 'A'
        .byte $18,$00,$3C,$00,$66,$00,$66,$00,$7E,$00,$66,$00,$66,$00,$00,$00
        ; Tile $09: Letra 'B'
        .byte $7C,$00,$66,$00,$66,$00,$7C,$00,$66,$00,$66,$00,$7C,$00,$00,$00
        ; Tile $0A: Letra 'V'
        .byte $66,$00,$66,$00,$66,$00,$66,$00,$66,$00,$3C,$00,$18,$00,$00,$00
        ; Tile $0B: Letra 'D'
        .byte $78,$00,$6C,$00,$66,$00,$66,$00,$66,$00,$6C,$00,$78,$00,$00,$00
        ; Tile $0C: Letra 'Y'
        .byte $66,$00,$66,$00,$3C,$00,$18,$00,$18,$00,$18,$00,$18,$00,$00,$00
        ; Tile $0D: Letra 'G'
        .byte $3C,$00,$66,$00,$60,$00,$6E,$00,$66,$00,$66,$00,$3E,$00,$00,$00
        ; Tile $0E: Letra 'M'
        .byte $63,$00,$77,$00,$7F,$00,$6B,$00,$63,$00,$63,$00,$63,$00,$00,$00
        ; Tile $0F: Bloco Sólido Preto (Cor 2 = Bitplane 1 todo $FF)
        .byte $00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$FF,$00,$FF
         ; Tile $10: Letra 'F'
        .byte $7E,$00,$60,$00,$60,$00,$7C,$00,$60,$00,$60,$00,$60,$00,$00,$00
        ; Tile $11: Letra 'S'
        .byte $3C,$00,$66,$00,$60,$00,$3C,$00,$06,$00,$66,$00,$3C,$00,$00,$00
        ; Tile $12: Número '1'
        .byte $18,$00,$38,$00,$18,$00,$18,$00,$18,$00,$18,$00,$7E,$00,$00,$00
        ; Tile $13: Número '2'
        .byte $3C,$00,$42,$00,$02,$00,$0C,$00,$30,$00,$40,$00,$7E,$00,$00,$00
        ; Tile $14: Letra 'I'
        .byte $3C,$00,$18,$00,$18,$00,$18,$00,$18,$00,$18,$00,$3C,$00,$00,$00
        ; Tile $15: Vírgula ','
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$18,$00,$18,$00,$30,$00,$00,$00
        ; Tile $16: Exclamação '!'
        .byte $18,$00,$18,$00,$18,$00,$18,$00,$18,$00,$00,$00,$18,$00,$00,$00
        ; Tile $17: Aspas '"'
        .byte $66,$00,$66,$00,$24,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        ; Tile $18: Letra 'L'
        .byte $60,$00,$60,$00,$60,$00,$60,$00,$60,$00,$60,$00,$7E,$00,$00,$00
        ; Tile $19: Letra 'T'
        .byte $7E,$00,$18,$00,$18,$00,$18,$00,$18,$00,$18,$00,$18,$00,$00,$00
        ; Tile $1A: Letra 'N'
        .byte $66,$00,$76,$00,$7E,$00,$6E,$00,$66,$00,$66,$00,$66,$00,$00,$00
        ; Tile $1B: Letra 'P'
        .byte $7C,$00,$66,$00,$66,$00,$7C,$00,$60,$00,$60,$00,$60,$00,$00,$00


.segment "CODE"


;-------------------------------------------------------------------------------
;   This initializes the demo
;-------------------------------------------------------------------------------
.proc   InitDemo
       
       PHP
        sep #$20                ; Ensure A = 8-bit
        .a8

        ; 1. Disable NMI and IRQ immediately before touching PPU/VRAM or APU
        stz NMITIMEN

        ; 2. Force blank screen (INIDISP = $80) so VRAM/CGRAM/OAM writes are safe
        lda #$80
        sta INIDISP

        ; 3. Disable HDMA channels during stage transition
        stz HDMAEN
       
        ; --- GARANTIA DE HARDWARE REAL ---
        sep #$20                        ; Garante Acumulador em 8-bit (.a8)
        rep #$10                        ; FORÇA índices X e Y em 16-bit (.i16) para o loop de 512 bytes



        ; No InitDemo (Init.s):
        stz Camera_X
        stz Camera_X + 1

        stz GameOver_Shown
        stz SlowMo_Counter
        stz HUD_Dirty_Flag
        stz Screen_Shake_Timer

        stz Go_Sign_Timer
        stz Go_Sign_Dirty

        stz Rave_Mode_Active
        stz Super_Rave_Timer
        stz Super_Rave_Timer + 1

        stz Techno_Text_Drawn

        stz Britney_VRAM_Loaded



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

        LDA #1
        sta HUD_Dirty_Flag
        ; --- 1. LIMPEZA ESTRITA DA OAMMIRROR EM HARDWARE REAL ---
        ; Joga todos os 128 sprites para fora da tela (Y = $E0) para evitar lixo visual
        ldx #0
:       lda #0                          ; X = 0
        sta OAMMIRROR, x
        inx
        lda #$E0                        ; Y = 224 (Escondido)
        sta OAMMIRROR, x
        inx
        lda #0                          ; Tile = 0, Atributos = 0
        sta OAMMIRROR, x
        inx
        inx                             
        cpx #512                        ; Se X for de 8-bit, isso trava para sempre. Com rep #$10 funciona.
        bcc :-

        ; Zera a High OAM Table (32 bytes finais de tamanho/9º bit do X)
        ldx #512
        lda #0
:       sta OAMMIRROR, x
        inx
        cpx #544
        bcc :-

        ; --- 2. CARGA DE GRÁFICOS PARA VRAM ---
        ; ◄ PLANILHA 1: HEROI + PENNYCRAB (Envia para o offset $0000)
        tsx                             
        pea $0000                       ; DestVRAM ($0C-$0D)
        lda #^SpriteData                ; SrcBank  ($0B) -> $01
        pha
        pea .loword(SpriteData)         ; SrcOffset ($09-$0A)
        rep #$20                        
        lda #$2000                      ; NumBytes ($07-$08)
        pha                             
        sep #$20                        
        jsr LoadVRAM                   
        txs                             

        ; ◄ PLANILHA 2: VADERCRAB (Envia para o offset $1000)
        tsx                             
        pea $1000                       ; DestVRAM ($0C-$0D)
        lda #^VaderData                 ; SrcBank  ($0B) -> $01
        pha
        pea .loword(VaderData)          ; SrcOffset ($09-$0A)
        rep #$20                        
        lda #$2000                      ; NumBytes ($07-$08)
        pha                             
        sep #$20                        
        jsr LoadVRAM                   
        txs                             ; Restaura o Stack perfeitamente


        ; --- 3. CARGA DE CORES PARA CGRAM ---
        ; Altera a Cor 00 diretamente via hardware para manter a TELA AZUL
        stz CGADD                       ; Seleciona o índice $00 da CGRAM (Cor de Fundo)
        lda #$90                        ; Byte Baixo do Azul Puro do SNES ($00)
        sta CGDATA                      ; Envia para a PPU
        lda #$F2                        ; Byte Alto do Azul Puro do SNES ($7C)
        sta CGDATA                      ; Envia para a PPU (Escrita dupla finalizada)
       

         ; --- CARGA DIRETA DA PALETA DOS SPRITES NO ÍNDICE $80 DA CGRAM ---
        lda #$80                        ; Paleta dos Sprites inicia no índice $80
        sta CGADD
        ldx #0
@LoadSpritePalLoop:
        lda f:ColorData, x              ; Lê com endereço completo de 24-bit (f:)
        sta CGDATA
        inx
        cpx #32                         ; 32 bytes (16 cores de 2 bytes)
        bcc @LoadSpritePalLoop




        ; --- 4. INICIALIZAÇÃO DAS ARMAS ---
        JSR InitAllWeapons

        



        ; 3. RESTAURAÇÃO DE MODO PARA O RESTANTE DO INIT.S
        sep #$20                        ; Retorna Acumulador para 8-bit (.a8)
        .a8
        ; Índices X/Y continuam em 16-bit (.i16) de forma segura.



        ; Aponta Stage_Script_Ptr conforme a fase escolhida (0 = Fase 1, 1 = Fase 2)
        rep #$20
        .a16
        lda Current_Stage
        and #$00FF
        asl                             ; Multiplica por 2 (cada ponteiro tem 2 bytes)
        tax
        lda f:Stage_Scripts_Table, x
        sta Stage_Script_Ptr
        sep #$20
        .a8



        ; --- INICIALIZAÇÃO DOS INIMIGOS MELEE ---
        JSR InitAllMeleeCrabs
        
        JSR ResetEnemyBullets
        
        JSR ResetSpecialItems






; -----------------------------------------------------------------------------
; ----------- NOVO: INICIALIZAÇÃO DO BIGHERO (32x64)
; -----------------------------------------------------------------------------
 
        ; BigHero X_Pos = 20 (16-bit)
        rep #$20
        .a16
        lda #20
        STA BigHero + BigHeroStruct::X_Pos
        sep #$20
        .a8



        lda #100                        ; Nasce em uma altura boa de chão (eixo Z)
        sta BigHero + BigHeroStruct::Y_Pos

        lda #6                          ; Gasta 6 blocos na OAMMIRROR
        sta BigHero + BigHeroStruct::Tile_Count

        lda #8                          ; Velocidade do relógio de passos (8 frames por passada)
        sta BigHero + BigHeroStruct::Anim_Timer
        
        lda #0                          ; Começa com o frame de pé parado (guarda)
        sta BigHero + BigHeroStruct::Anim_Frame

        lda #00                          ; Começa com o sem arma
        sta BigHero + BigHeroStruct::Current_Weapon_ID

        
        lda #$01
        STA BigHero + BigHeroStruct::Hurtbox_Active
        
        LDA #STATE_WALKING
        sta BigHero + BigHeroStruct::State
        stz BigHero + BigHeroStruct::Dying_Timer
        stz BigHero + BigHeroStruct::Dying_Anim_Timer
        stz BigHero + BigHeroStruct::Dying_Anim_Frame

        stz BigHero + BigHeroStruct::Dodge_Timer
        stz BigHero + BigHeroStruct::Dodge_Cooldown


        LDA #08
        sta BigHero + BigHeroStruct::HP
        STA BigHero + BigHeroStruct::Max_HP
        
        LDA #10
        sta BigHero + BigHeroStruct::Super_Meter


; =========== FIM BIGHERO

;------------- cria Bullet

        ; BigHero X_Pos = 20 (16-bit)
        rep #$20
        .a16
        lda #364
        sta Bullet + BulletStruct::X_Pos
        sep #$20
        .a8
        
        lda #250                        ; Nasce em uma altura boa de chão (eixo Z)
        sta Bullet + BulletStruct::Y_Pos

        lda #BULLET_STATE_INACTIVE
        sta Bullet + BulletStruct::Active

        lda #$EE
        sta Bullet + BulletStruct::Tile_ID

        lda #$01 
        sta Bullet + BulletStruct::Speed_X
                 

; =========== FIM bullet

;------------- cria Bullet2

        rep #$20
        .a16
        lda #364
        sta Bullet2 + BulletStruct::X_Pos
        sep #$20
        .a8
        
        lda #250                        ; Nasce em uma altura boa de chão (eixo Z)
        sta Bullet2 + BulletStruct::Y_Pos

        lda #BULLET_STATE_INACTIVE
        sta Bullet2 + BulletStruct::Active

        lda #$84
        sta Bullet2 + BulletStruct::Tile_ID

        lda #$01 
        sta Bullet2 + BulletStruct::Speed_X
                 

; =========== FIM bullet2
         JSR InitRNG    ; Define a semente inicial do gerador de números aleatórios


        ; --- 5. CONFIGURAÇÃO DE VELOCIDADE E REGISTRADORES PPU ---
        lda #SPRITE_SPEED
        sta HOR_SPEED
        sta VER_SPEED

        ; ARQUITETURA BEAT 'EM UP: Configura tamanho base de sprites
        ; %01100000 ($60) -> Bits 7-5 = 011 significa: 16x16 (Pequeno) e 32x32 (Grande)
        ; Name Selection continua em $0000 na VRAM
        lda #%01100000                  
        sta OBJSEL
        
        ; Ativa a camada de Sprites (Main Screen Objs)
        lda #$10
        STA TM
        

        JSR initBG
        
        sep #$20                ; Garante A em 8-bit!
        .a8

;=== codigo para degrade no ceu e chao
        lda #$02                        ; Habilita Color Math usando a Fixed Color (COLDATA)
        sta CGSWSEL                      ; $2130

        lda #$A3                        ; Bit 7 = Subtrair cor (escurecer) | Bits 5,1,0 = Afeta Backdrop, BG2 e BG1
        ; (Dica: use #$23 em vez de #$A3 se quiser SOMAR luz/pôr-do-sol em vez de escurecer)
        sta CGADSUB                     ; $2131

;=== fim codigo para degrade no ceu e chao

        ; Zera scroll inicial de BG1 e BG2 (write-twice)
        stz BG1HOFS
        stz BG1HOFS
        stz BG1VOFS
        stz BG1VOFS

        stz BG2HOFS
        stz BG2HOFS
        stz BG2VOFS
        stz BG2VOFS


        ;LDA #1
        ;STA Rave_Mode_Active

        JSR InitAudio                   ; ◄ AQUI! Antes de ligar o NMITIMEN ($81)

        ; Libera o blackout, coloca o brilho no máximo
        lda #$0f
        sta INIDISP

        ; Habilita NMI e leitura automática de controles (Joypad Auto-polling)
        lda #$81
        sta NMITIMEN

        plp
        rts                    
.endproc

.proc   initBG
        php
        sep #$20
        rep #$10
        .a8
        .i16

             ; --- 1. CARGA DIRETA DAS PALETAS DE BG (ÍNDICE $00 DA CGRAM) ---
        stz CGADD                       ; Começa no índice 0 da CGRAM
        ldx #0
@LoadPalLoop:
        lda f:Test_BG_Palettes, x
        sta CGDATA
        inx
        cpx #64                         ; 64 bytes (Paleta 0 e Paleta 1)
        bcc @LoadPalLoop

        ; Pinta o céu padrão da Fase 1 (Cor $00 = Azul claro)
        stz CGADD
        lda #$90
        sta CGDATA
        lda #$F2
        sta CGDATA

        ; Se Current_Stage == 1 (Fase 2), sobrescreve o céu (Cor $00) com cor de anoitecer
        lda Current_Stage
        cmp #1
        bne @SkipNightSky
        stz CGADD
        lda f:Stage2_Sky_Color
        sta CGDATA
        lda f:Stage2_Sky_Color + 1
        sta CGDATA
@SkipNightSky:


        ; --- 2. CARGA DIRETA DOS TILES DE BG PARA VRAM ($2000) ---
        lda #$80
        sta VMAINC                      ; Incrementa endereço VRAM após escrita no byte alto
        ldx #$2000
        stx VMADDL                      ; Endereço de destino: $2000

        ldx #0
@LoadTilesLoop:
        lda f:Test_BG_Tiles, x
        sta VMDATAL
        inx
        lda f:Test_BG_Tiles, x
        sta VMDATAH
        inx
        cpx #96                         ; 3 tiles x 32 bytes = 96 bytes
        bcc @LoadTilesLoop


        ; --- 2B. CARGA DOS TILES DO HUD (BG3) PARA VRAM ($6000) ---
        lda #$80
        sta VMAINC
        ldx #$6000
        stx VMADDL

        ldx #0
@LoadHUDTilesLoop:
        lda f:HUD_BG3_Tiles, x
        sta VMDATAL
        inx
        lda f:HUD_BG3_Tiles, x
        sta VMDATAH
        inx
        cpx #(28 * 16)                  
        bcc @LoadHUDTilesLoop

         ; --- 2C. CARGA DOS 130 TILES 2BPP DO "GO GO GO!" + HOLOFOTES (VRAM $60A0 = Tile $14) ---
        ldx #0
@LoadBritneyTilesLoop:
        lda f:Britney_CHR, x
        sta VMDATAL
        inx
        lda f:Britney_CHR, x
        sta VMDATAH
        inx
        cpx #(128 * 16)                 ; 2.080 bytes (128 tiles GO GO GO + 2 tiles holofote)
        bcc @LoadBritneyTilesLoop

        ; --- 2D. CARGA DA PALETA DA BRITNEY NA SUB-PALETA 2 DO BG3 (CGRAM Índice $08) ---
        lda #$08                        ; Sub-paleta 2 do BG3 (4 cores = 8 bytes)
        sta CGADD
        ldx #0
@LoadBritneyPalLoop:
        lda f:Britney_PAL, x
        sta CGDATA
        inx
        cpx #8
        bcc @LoadBritneyPalLoop


        ; --- 2E. CARGA DOS TILES 16x16 DE "TECHNO" (VRAM $64C0 = Tile $98) ---
        lda #$80
        sta VMAINC
        LDX #$6700                      ; $6000 + ($E0 * 8 words) = $6700
        stx VMADDL

        ldx #0
@LoadTechnoTilesLoop:
        lda f:Techno_Big_Tiles, x
        sta VMDATAL
        inx
        lda f:Techno_Big_Tiles, x
        sta VMDATAH
        inx
        cpx #(24 * 16)                  ; 6 letras * 4 tiles 8x8 * 16 bytes = 384 bytes
        bcc @LoadTechnoTilesLoop

        ; --- 2F. PALETA VERMELHA PARA "TECHNO" NA SUB-PALETA 1 DO BG3 (CGRAM $04) ---
        lda #$04                        ; Sub-paleta 1 (cores $04, $05, $06, $07)
        sta CGADD
        ; Cor 0 ($04): Transparente
        stz CGDATA
        stz CGDATA
        ; Cor 1 ($05): Vermelho Puro Intenso (RGB555: R=31, G=0, B=0 -> $001F)
        lda #$1F
        sta CGDATA
        lda #$00
        sta CGDATA
        ; Cor 2 ($06): Contorno Preto Sólido ($0000)
        stz CGDATA
        stz CGDATA
        ; Cor 3 ($07): Brilho Vermelho/Laranja ($00FF)
        lda #$FF
        sta CGDATA
        lda #$00
        sta CGDATA



        ; Limpa o Tilemap do BG3 ($5000 a $53FF) com Tile $00 (Transparente)
        ldx #$5000
        stx VMADDL
        ldx #0
        
        ; Limpa o Tilemap do BG3 ($5000 a $53FF) com Tile $00 (Transparente)
        jsr ClearBG3Tilemap


        ; ; Limpa os Tilemaps de BG1 e BG2 ($4000 a $4FFF) antes de construir o cenário
        ; lda #$80
        ; sta VMAINC
        ; ldx #$4000
        ; stx VMADDL


        
        ; --- 3. GERA OS MAPAS DE TELA NA VRAM ---
        jsr BuildTestBackgrounds

        ; --- 4. CONFIGURAÇÃO DE MODO DE VÍDEO E CAMADAS ---
        lda #$09                        ; BG Mode 1 + Bit 3 ligado ($08) = BG3 com PRIORIDADE MÁXIMA!
        sta BGMODE

        lda #$41                        ; Tilemap BG1 em $4000 (64x32)
        sta BG1SC

        lda #$49                        ; Tilemap BG2 em $4800 (64x32)
        sta BG2SC

        lda #$50                        ; Tilemap BG3 em $5000 (32x32) -> 5000 >> 8 = $50
        sta BG3SC

        lda #$22                        ; Tilesets de BG1 e BG2 apontam para VRAM $2000
        sta BG12NBA

        lda #$06                        ; Tileset do BG3 aponta para VRAM $6000 -> ($6000 >> 12) = $06
        sta BG34NBA

        ; Zera o scroll inicial das TRÊS camadas (BG3 nunca vai se mexer!)
        stz BG1HOFS
        stz BG1HOFS
        stz BG1VOFS
        stz BG1VOFS

        stz BG2HOFS
        stz BG2HOFS
        stz BG2VOFS
        stz BG2VOFS

        stz BG3HOFS
        stz BG3HOFS
        stz BG3VOFS
        stz BG3VOFS

        ; --- 5. ATIVA SPRITES + BG1 + BG2 + BG3 ---
        lda #$17                        ; OBJ ($10) + BG3 ($04) + BG2 ($02) + BG1 ($01) = $17
        sta TM


        plp
        rts
.endproc

.proc InitAllMeleeCrabs
        php
        sep #$20
        rep #$10
        .a8
        .i16

        ldx #.loword(VaderCrab)
        jsr SetupDefaultMeleeStats

        ldx #.loword(DengueCrab)
        jsr SetupDefaultMeleeStats

        ldx #.loword(RapaNuiCrab)
        JSR SetupDefaultMeleeStats
        
        LDX #.loword(PennyCrab)
        jsr SetupDefaultMeleeStats

        plp
        rts
.endproc




.proc   SetupDefaultMeleeStats
        .a8
        .i16

        lda #12
        sta a:MeleeCrabStruct::Tile_Count, x

        lda #$09
        sta a:MeleeCrabStruct::Walk_Anim_Speed, x

        lda #$04
        sta a:MeleeCrabStruct::Anim_Timer, x
        stz a:MeleeCrabStruct::Anim_Frame, x

        lda #$08
        sta a:MeleeCrabStruct::Preparing_Anim_Timer, x
        stz a:MeleeCrabStruct::Preparing_Anim_Frame, x
        sta a:MeleeCrabStruct::Attacking_Anim_Timer, x
        sta a:MeleeCrabStruct::Attacking_Timer, x
        stz a:MeleeCrabStruct::Attacking_Anim_Frame, x

        stz a:MeleeCrabStruct::HurtTimer, x
        stz a:MeleeCrabStruct::Resting_Timer, x
        stz a:MeleeCrabStruct::Dying_Timer, x
        stz a:MeleeCrabStruct::Hitbox_Active, x

        lda #STATE_DEAD
        sta a:MeleeCrabStruct::State, x

        lda #06
        STA a:MeleeCrabStruct::HP, x
        
        stz a:MeleeCrabStruct::Drop_Type, x
        

        rts
.endproc


.proc SetupPreSpawnMeleeStats
        .a8
        .i16

        jsr SetupDefaultMeleeStats      ; Preenche todos os campos padrão

        lda #$08
        sta a:MeleeCrabStruct::Anim_Timer, x
        stz a:MeleeCrabStruct::Spawn_Vel_Y, x
        stz a:MeleeCrabStruct::Spawn_Anim_Timer, x

        lda #STATE_PRE_SPAWN
        sta a:MeleeCrabStruct::State, x
        rts
.endproc


.proc InitAllWeapons
        php
        rep #$30                        ; .a16, .i16
        .a16
        .i16

        ; 1. Zera toda a WRAM dos 5 slots (WeaponA até WeaponE)
        lda #0
        ldx #.loword(WeaponA)
@ClearLoop:
        sta a:0, x
        inx
        inx
        cpx #(.loword(WeaponE) + .sizeof(WeaponStruct))
        bcc @ClearLoop

        ; 2. Marca todos os slots do pool como INACTIVE (3)
        ldx #0
@SetInactiveLoop:
        cpx #(WEAPON_POOL_COUNT * 2)
        bcs @Done
        lda a:Weapon_Pool, x
        tay
        sep #$20
        .a8
        lda #WEAPON_STATE_INACTIVE
        sta a:WeaponStruct::Active, y
        rep #$20
        .a16
        inx
        inx
        bra @SetInactiveLoop

@Done:
        plp
        rts
.endproc


; -----------------------------------------------------------------------------
; SetupWeaponStats
; Entrada: Y = Ponteiro 16-bit do slot (WeaponA..WeaponD) já com ID, Tile_ID e Tile_Size
; -----------------------------------------------------------------------------
.proc SetupWeaponStats
        .a8
        .i16

        lda #0
        sta a:WeaponStruct::Speed_X, y
        sta a:WeaponStruct::Speed_Y, y
        sta a:WeaponStruct::Target_Y, y
        sta a:WeaponStruct::Melee_Timer, y
        sta a:WeaponStruct::Melee_Frame, y
        sta a:WeaponStruct::Anim_Variation, y
        sta a:WeaponStruct::Hitbox_Active, y

        lda #WEAPON_STATE_GROUND
        sta a:WeaponStruct::Active, y

        rts
.endproc


; =============================================================================
;   UpdateRaveBritneyVRAM (Chamado no NMIHandler)
;   Troca VRAM $0000 (Página 0) e Paleta de Sprite 1 ($90) entre SpriteData e BritneySnes
; =============================================================================
.proc UpdateRaveBritneyVRAM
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
        lda Rave_Mode_Active
        beq @CheckRestoreHero

        ; --- RAVE ATIVA: Se Britney ainda não está na VRAM $0000, carrega agora ---
        lda Britney_VRAM_Loaded
        bne @Exit

        lda #1
        sta Britney_VRAM_Loaded

        lda #$80
        sta INIDISP

        tsx
        pea $0000                       ; Destino VRAM Word $0000 (Página 0, Tile $00)
        lda #^BritneySnes_CHR
        pha
        pea .loword(BritneySnes_CHR)
        rep #$20
        lda #$1000                      ; 4096 bytes = 64x128 pixels em 4bpp
        pha
        sep #$20
        jsr LoadVRAM
        txs

        ; Carrega britney_snes.pal na Paleta de Sprite 1 (CGRAM índice $90 -> Attr $32)
        lda #$90
        sta CGADD
        ldx #0
@LoadBritneySnesPal:
        lda f:BritneySnes_PAL, x
        sta CGDATA
        inx
        cpx #32
        bcc @LoadBritneySnesPal

        lda #$0F
        sta INIDISP
        bra @Exit

@CheckRestoreHero:
        ; --- RAVE TERMINOU: Restaura SpriteData ($0000) e ColorData ($80) ---
        lda Britney_VRAM_Loaded
        beq @Exit

        stz Britney_VRAM_Loaded

        lda #$80
        sta INIDISP

        tsx
        pea $0000                       ; Restaura VRAM $0000 (Herói + Armas)
        lda #^SpriteData
        pha
        pea .loword(SpriteData)
        rep #$20
        lda #$1000                      ; Restaura os 4KB sobrescritos do SpriteData
        pha
        sep #$20
        jsr LoadVRAM
        txs

        ; Restaura a paleta original dos sprites (CGRAM $80..$9F)
        lda #$80
        sta CGADD
        ldx #0
@RestoreSpritePal:
        lda f:ColorData, x
        sta CGDATA
        inx
        cpx #64                         ; Restaura Paleta 0 ($80) e Paleta 1 ($90)
        bcc @RestoreSpritePal

        lda #$0F
        sta INIDISP

@Exit:
        plp
        rts
.endproc
; =============================================================================
;   DrawRaveBritney
;   Desenha a Britney 64x112 dançando (flip horizontal a cada 10 frames!)
;   Preserva X (ponteiro atual da OAMMIRROR)
; =============================================================================
.proc DrawRaveBritney
        php
        sep #$20
        rep #$10
        .a8
        .i16

        lda Rave_Mode_Active
        bne @Active
        jmp @Done

@Active:
        phx                             ; Salva ponteiro da OAMMIRROR

        ; Calcula (Super_Rave_Timer / 10) & 1 usando apenas A e Y
        lda Super_Rave_Timer
        ldy #0
@Div10Loop:
        cmp #10
        bcc @DivDone
        sbc #10                         ; Carry garantido = 1 pelo cmp #10
        iny
        bra @Div10Loop

@DivDone:
        tya
        and #$01                        ; 0 = Normal ($32) | 1 = H-Flip ($72)
        sta z:DP_TEMP_00

        plx                             ; Restaura ponteiro da OAMMIRROR
        ldy #0
@Loop:
        cpx #512
        bcs @Done

        ; --- 1. COORDENADA X ---
        lda a:Britney_Layout_64x128, y
        pha
        lda z:DP_TEMP_00
        beq @NormalX
        ; Espelhado: X_flip = 48 - X_orig
        pla
        sta z:DP_TEMP_01
        lda #48
        sec
        sbc z:DP_TEMP_01
        bra @WriteX
@NormalX:
        pla
@WriteX:
        sta OAMMIRROR, x
        inx
        iny

        ; --- 2. COORDENADA Y ---
        lda a:Britney_Layout_64x128, y
        sta OAMMIRROR, x
        inx
        iny

        ; --- 3. TILE ID ---
        lda a:Britney_Layout_64x128, y
        sta OAMMIRROR, x
        inx
        iny

        ; --- 4. ATRIBUTOS ($32 Normal | $72 com Bit 6 H-Flip ligado) ---
        lda z:DP_TEMP_00
        beq @NormalAttr
        lda #$72                        ; Prioridade 3 + Paleta 1 + H-Flip ($40)
        bra @WriteAttr
@NormalAttr:
        lda #$32                        ; Prioridade 3 + Paleta 1
@WriteAttr:
        sta OAMMIRROR, x
        inx
        iny

        cpy #124                         ; 22 sprites * 4 bytes = 88 bytes
        bcc @Loop

@Done:
        plp
        rts
.endproc
