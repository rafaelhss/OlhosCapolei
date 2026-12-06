.ifndef GAME_CONSTANTS_INC
GAME_CONSTANTS_INC = 1
; -----------------------------------------------------------------------------
;   File: GameConstants.inc
;   Description: Constant values and unified memory maps used by OlhosCapolei
; -----------------------------------------------------------------------------

;----- Game Constants ----------------------------------------------------------
ROM_BASE        = $0000
SCREEN_LEFT     = $00   ; Limite esquerdo da tela = 0
SCREEN_RIGHT    = $ff   ; Limite direito da tela = 255
SCREEN_TOP      = $00   ; Limite superior da tela = 0
SCREEN_BOTTOM   = $df   ; Limite inferior da tela = 223

; --- Estados Globais do Jogo (Menu vs Gameplay) ---
GAME_STATE_MENU    = 0
GAME_STATE_PLAYING = 1




; --- Máquina de Estados Geral ---
STATE_WALKING   = 0
STATE_PREPARING = 1
STATE_ATACKING  = 2
STATE_RESTING   = 3

STATE_HURT_NOT  = 4
STATE_HURT      = 5

STATE_DYING     = 6
STATE_DEAD      = 7

STATE_SPAWNING = 8
STATE_PRE_SPAWN = 9

STATE_DODGING   = 10    ; Estrela / Evasão acrobática do hero




BULLET_STATE_INACTIVE = 0
BULLET_STATE_ACTIVE = 1

BULLET_SPEED = $07

WEAPON_STATE_EQUIPPED = 0  ; Coletada, colada na mão do herói
WEAPON_STATE_GROUND   = 1  ; Esperando no chão para ser coletada
WEAPON_STATE_THROWN   = 2  ; Voando pelo ar em parábola
WEAPON_STATE_INACTIVE = 3



;- tipos de inimigo
ENEMY_TYPE_VADER  = 0 ; dhart VaderCrab
ENEMY_TYPE_RAPA   = 1 ; Rapa nui crab
ENEMY_TYPE_DENGUE = 2 ; Dengue crab
ENEMY_TYPE_PENNY = 3 ; Dengue crab

; --- Flags de Tipo de Evento do Stage Director (Byte 5) ---
SPAWN_KIND_WEAPON = $80


; --- Configurações de Sprites e Velocidade ---
SPRITE_SIZE     = $08   ; Sprites base são 8x8 pixels
SPRITE_SPEED    = $01   ; Velocidade base do herói



; --- Limites Preventivos contra Underflow (Zonas de Amortecimento) ---
HERO_SAFE_LIMIT         = (SPRITE_SPEED + SPRITE_SPEED) 
HERO_SCREEN_SAFE_LIMIT  = SCREEN_RIGHT - HERO_SAFE_LIMIT

OAMMIRROR_SIZE          = $0220 ; Espelho OAM comporta 128 sprites (4 bytes cada)
OAM_EXTRA_OFFSET        = $0200 ; Aponta exatamente para o primeiro byte da Tabela OAM Extra

; --- Máscaras de Hardware dos Botões do Controle (16-bit Auto-polling) ---
Y_BUTTON        = $4000
UP_BUTTON       = $0800
DOWN_BUTTON     = $0400
LEFT_BUTTON     = $0200
RIGHT_BUTTON    = $0100
A_BUTTON        = $0080
B_BUTTON        = $8000
X_BUTTON        = $0040 ; Centralizado para coleta e ações de herói
; --- Botão Start (16-bit Auto-polling) ---
START_BUTTON       = $1000

; =============================================================================
; MAPA CENTRALIZADO DE ALOCAÇÃO DA DIRECT PAGE (DP MEMORY LAYOUT)
; =============================================================================
; --- Zona Volátil Geral (Rascunhos Rápidos da CPU - Compartilhada em Sub-rotinas) ---
DP_TEMP_00              = $00
DP_TEMP_01              = $01
DP_TEMP_02              = $02
DP_TEMP_03              = $03
DP_TEMP_CALC            = $05   ; ◄ ADICIONE ISSO: Rascunho isolado para matemática de ponteiros

DP_TEMP_06_WORD              = $06
DP_TEMP_07_BYTE              = $09
;DP_TARGET_ENEMY_Y              = $08
;continua as DP_TEMP mais abaixo


; --- Zona Exclusiva do Subsistema do Herói (BigHero.s) ---
DP_HERO_LAYOUT_PTR      = $0A   ; Ocupa $0A e $0B (Ponteiro de 16-bit para matriz de animação na ROM)
DP_HERO_OAM_BACKUP      = $0C   ; Ocupa $0C e $0D (Preserva temporariamente o reg X OAM)

; --- Zona Exclusiva do Subsistema de Armas e Projéteis (Weapon.s) ---
DP_WEAPON_TILE_TMP      = $10   ; Ocupa $10 (Guarda o Tile_ID do item arremessável)
DP_WEAPON_OAM_BACKUP    = $12   ; Ocupa $12 e $13 (Preserva temporariamente o reg X OAM)
DP_WEAPON_POOL_PTR      = $14   ; Ocupa $14 (Índice de controle de varredura da RAM do Pool)

DP_VADER_LAYOUT_PTR   = $16 ; Usa $16, $17, $18 (Ponteiro Longo de 24 bits)
DP_ENEMY_STRUCT_PTR   = $19 ; Usa $19, $1A, $1B (Ponteiro Longo de 24 bits)
DP_ENEMY_X            = $1C ; Usa $1C, $1D
DP_ENEMY_Y            = $1E ; Usa $1E, $1F
DP_ENEMY_FACING       = $20 ; Usa $20, $21

DP_MELEE_CRAB_LAYOUT_PTR   = $22 ; Usa $22, $23, $24 (Ponteiro Longo de 24 bits)
DP_MELEE_CRAB_STRUCT_PTR   = $25 ; Usa $25, $26, $27 (Ponteiro Longo de 24 bits)
DP_MELEE_CRAB_X            = $28 ; Usa $28, $29
DP_MELEE_CRAB_Y            = $2A ; Usa $2A, $2B
DP_MELEE_CRAB_FACING       = $2C ; Usa $2C, $2D

DP_HERO_CENTER_X         = $2E ; Usa $2E e $2F
DP_HERO_CENTER_Y         = $30 ; Usa $30



DP_TEMP_07 = $32
DP_TEMP_08 = $34
DP_TEMP_09 = $36

DP_ENEMY_DRAW_X = $38
DP_ENEMY_DRAW_Y = $3A

DP_TEMP_10 = $3C



;mais coisas de DP. depois mudar o nome
Temp_Calc_1 = $3C
Temp_Calc_2 = $3E
Temp_Calc_3 = $40
Temp_Calc_4 = $42
AI_Role_Counter = $44   ; 1 byte ($44) - Contador de papéis (0..3)
AI_Role0_Side   = $45   ; 1 byte ($45) - Lado do Papel 0 (0=Esq, 1=Dir)
AI_Role2_Side   = $46   ; 1 byte ($46) - Lado do Papel 2 (0=Esq, 1=Dir)
AI_Current_Side = $47   ; 1 byte ($47) - Lado do inimigo atual (0=Esq, 1=Dir)



;DP_TARGET_ENEMY_X_DEBUGDENGUE              = $30    
;DP_TARGET_ENEMY_Y_DEBUGDENGUE              = $31



; --- Categorias Unificadas de Armas ---
WEAPON_TYPE_MELEE      = $00  ; Arma Branca (Cano, Faca, Pau)
WEAPON_TYPE_PROJECTILE = $01  ; Arma de Disparo/Arremesso (Pedra, Pistola, Bazuca)
WEAPON_TYPE_THROWABLE  = $02  ; Arma jogavel (pedra, martelo, bosta)


; --- Tabela Oficial de IDs de Armas ---
WEAPON_ID_UNARMED      = 0
WEAPON_ID_KNIFE        = 1
WEAPON_ID_PIPE         = 2
WEAPON_ID_WOOD         = 3
WEAPON_ID_ROCK         = 4    ; Pedra de Arremesso oficial do jogo
WEAPON_ID_PISTOL       = 5
WEAPON_ID_CHAIN      = 6
WEAPON_ID_HAMMER       = 7


; Em GameConstants.inc:
STREET_TOP_Y    = 96    ; Meio-fio (onde começam os prédios)
STREET_BOTTOM_Y = 159   ; Limite inferior da rua (223 - 64)

MOVE_MODE_GROUND = 0    ; Terrestre (respeita STREET_TOP_Y)
MOVE_MODE_AIR    = 1    ; Aéreo (voa livremente acima de STREET_TOP_Y)




WORLD_LEFT       = 0
WORLD_RIGHT      = 2048
CAMERA_MAX_X     = (WORLD_RIGHT - 256)  ; 1792 ($0700) - limite máximo da borda esquerda da tela

; Zonas mortas da tela para empurrar a câmera (em coordenadas de tela 0..255)
CAMERA_SCROLL_RIGHT_EDGE = 140          ; Se o herói passar de X=140 na tela, câmera avança
CAMERA_SCROLL_LEFT_EDGE  = 80           ; Se o herói recuar abaixo de X=80 na tela, câmera recua


; =============================================================================
; DEFINIÇÕES DE ESTRUTURAS DE DADOS (WRAM TABLES)
; =============================================================================


; ======== BigHero (Estilo Beat 'em Up 32x64)
.struct BigHeroStruct
    X_Pos               .word   ; Posição X âncora (0-2048)
    Y_Pos               .byte   ; Posição Y âncora (0-255)
    Tile_Count          .byte   ; Quantidade de sprites na OAM
    Anim_Timer          .byte   ; Contador de frames da caminhada
    Anim_Frame          .byte   ; Frame atual dos pés (0 ou 1)
    Facing              .byte   ; $00 = Olhando para a Direita, $01 = Olhando para a Esquerda
    Hurtbox_Active      .byte   ; Controle de invencibilidade/vulnerabilidade
    Hurtbox_X1          .word   ; Retângulo AABB - Esquerda
    Hurtbox_X2          .word   ; Retângulo AABB - Direita
    Hurtbox_Y1          .byte   ; Retângulo AABB - Topo
    Hurtbox_Y2          .byte   ; Retângulo AABB - Base
    HurtTimer           .byte   ; Contador de hitstun (cara amassada)
    Current_Weapon_ID   .byte   ; Endereco da arma atualmente equipada (0 a 6)
    HP                 .byte    ; Pontos de vida do herói (0 a 255)
    Max_HP              .byte   ; Pontos de vida máximos do herói (0 a 255)
    State               .byte   ; STATE_WALKING, STATE_DYING, STATE_DEAD
    Dying_Timer         .byte   ; Timer total da animação de morte
    Dying_Anim_Timer    .byte   ; Velocidade de troca de frame na morte
    Dying_Anim_Frame    .byte   ; Frame atual da morte (0 ou 1)
    Dodge_Timer         .byte   ; Contador regressivo da estrela (16 -> 0)
    Dodge_Cooldown      .byte   ; Recarga após a estrela para evitar spam

.endstruct


; ======== MeleeCrab IA
.struct MeleeCrabStruct
    X_Pos                .word   
    Y_Pos                .byte   
    Tile_Count           .byte   
    Walk_Anim_Speed      .byte 
    Anim_Timer           .byte   
    Anim_Frame           .byte   
    Anim_Ptr             .res 2  
    Facing               .byte   
    State                .byte   
    State_Timer          .byte   
    Preparing_Timer      .byte   
    Preparing_Anim_Timer .byte   
    Preparing_Anim_Frame .byte
    Attacking_Timer      .byte   
    Attacking_Anim_Timer .byte   
    Attacking_Anim_Frame .byte  
    Dying_Timer      .byte   
    Dying_Anim_Timer .byte   
    Dying_Anim_Frame .byte    
    Resting_Timer        .byte 
    Hitbox_Active        .byte   
    Hitbox_X1            .word   
    Hitbox_X2            .word   
    Hitbox_Y1            .byte   
    Hitbox_Y2            .byte 
    Hurtbox_X1            .word   
    Hurtbox_X2            .word   
    Hurtbox_Y1            .byte   
    Hurtbox_Y2            .byte 
    HurtTimer            .byte
    Enemy_Type           .byte  
    Attack_Sector        .byte
    Target_Attack_X        .word
    Target_Attack_Y        .byte
    HP                    .byte ;   Pontos de vida do inimigo (0 a 255)
    Max_HP                .byte ;   Pontos de vida máximos do inimigo (0 a 255)   

    Trigger_Cam_X   .word   ; Posição X da Camera que dispara o pulo
    Spawn_Delay     .byte   ; Frames de atraso após Camera_X atingir Trigger_Cam_X
    Base_Ground_Y   .byte   ; Guarda o Y original do chão durante o arco do pulo
    Spawn_Vel_Y     .byte   ; Velocidade vertical do pulo (com sinal)
    Spawn_Anim_Timer .byte  ; Timer para alternar frames de Pre-Spawn/Spawn
    Movement_Mode    .byte   ; 0 = Terrestre, 1 = Aéreo
    Hit_Combo_Count     .byte   ; Conta pancadas consecutivas (1..4)
    Knockback_Vel_X     .byte   ; Velocidade por frame durante arremesso (ex: +5 ou -5)

 
.endstruct


; ======== Registro de Itens Soltos no Cenário
.struct WeaponStruct
    Active      .byte   ; 0 = Vazio, 1 = Visível no chão esperando coleta
    Weapon_ID   .byte   ; ID associado à Weapon_Data_Table (1 a 6)
    Tile_ID     .byte   ; Tile base do gráfico
    Tile_Size   .byte   ; Quantidade de tiles que compõem o weapon
    X_Pos       .word   
    Y_Pos       .byte   
    Speed_X     .byte   ; Velocidade horizontal do arremesso
    Speed_Y     .byte   ; Força vertical/parábola
    Target_Y    .byte   ; Guarda o pixel exato do chão onde a pedra pousa
    Melee_Timer .byte   ; Contador de frames de duração da porretada
    Melee_Frame .byte   ; ID do frame visual da animação (0, 1 ou 2)
    Anim_Variation .byte
    ; ◄ NOVOS CAMPOS EXCLUSIVOS DA SOLUÇÃO 2 (HITBOX DA ARMA BRANCA):
    Hitbox_Active       .byte   ; 1 = Janela de dano ativa, 0 = Inativa
    Hitbox_X1           .word   ; Limite Esquerdo
    Hitbox_X2           .word   ; Limite Direito
    Hitbox_Y1           .byte   ; Limite Superior
    Hitbox_Y2           .byte   ; Limite Inferior
.endstruct


.struct BulletStruct
    Active      .byte   ; 0 = Vazio, 1 = Visível no chão esperando coleta
    Tile_ID     .byte   ; Tile base do gráfico
    X_Pos       .word   
    Y_Pos       .byte   
    Speed_X     .byte   ; Velocidade horizontal do arremesso
.endstruct





.endif
