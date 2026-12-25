.IFNDEF GAME_CONSTANTS_INC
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
GAME_STATE_BOSS_TRANSITION = 2

; --- Índices das Fases (Current_Stage) ---
STAGE_TUTORIAL     = 0
STAGE_1            = 1
STAGE_1_5          = 2
STAGE_2            = 3
STAGE_COUNT        = 4


; --- Máquina de Estados Geral ---
STATE_WALKING   = 0
STATE_PREPARING = 1
STATE_ATACKING  = 2
STATE_RESTING   = 3
STATE_DYING     = 4
STATE_DEAD      = 5
STATE_SPAWNING  = 6
STATE_PRE_SPAWN = 7
STATE_DODGING   = 8    ; Estrela / Evasão acrobática do hero
STATE_DEFENDING = 9    ; Defesa com botão L

BULLET_STATE_INACTIVE = 0
BULLET_STATE_ACTIVE   = 1
BULLET_SPEED          = $07
BULLET_POOL_COUNT     = 2

WEAPON_STATE_EQUIPPED     = 0  ; Coletada, colada na mão do herói
WEAPON_STATE_GROUND       = 1  ; Esperando no chão para ser coletada
WEAPON_STATE_THROWN       = 2  ; Voando pelo ar em parábola (ou caindo do contêiner)
WEAPON_STATE_INACTIVE     = 3
WEAPON_STATE_TO_CONTAINER = 4  ; Subindo em direção ao contêiner reserva
WEAPON_STATE_CONTAINER    = 5  ; Guardada dentro do contêiner reserva no topo

WEAPON_POOL_COUNT     = 5

;- tipos de inimigo
ENEMY_TYPE_VADER         = 0 ; dhart VaderCrab
ENEMY_TYPE_RAPA          = 1 ; Rapa nui crab
ENEMY_TYPE_DENGUE        = 2 ; Dengue crab
ENEMY_TYPE_PENNY         = 3 ; Pennywise crab
ENEMY_TYPE_DENGUE_FLYING = 4 ; Dengue crab voador (cai para ENEMY_TYPE_DENGUE no 1º hit)
ENEMY_TYPE_CRATE         = 5 ; Pirâmide de 10 caixas destrutíveis (4-3-2-1)


ENEMY_BULLET_POOL_COUNT = 2
ENEMY_BULLET_MISSILE    = 2        ; Projétil rápido em linha reta (DengueFlying)
FLYING_ALTITUDE         = 48       ; Altura visual do voo acima do plano do chão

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
START_BUTTON    = $1000
R_BUTTON        = $0010 ; Botão R (Contêiner de Arma Reserva)
L_BUTTON        = $0020 ; Botão L (Defesa / Guarda)


MEDIUM_CRAB_POOL_COUNT = 4

.INCLUDE "DirectPage.inc"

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
WEAPON_ID_CHAIN        = 6
WEAPON_ID_HAMMER       = 7

STREET_TOP_Y    = 96    ; Meio-fio (onde começam os prédios)
STREET_BOTTOM_Y = 159   ; Limite inferior da rua (223 - 64)

SWARM_TOP_Y     = 143   ; Topo da rua onde eles brotam
SWARM_COUNT     = 16    ; Quantidade simultânea de mini crabs

WORLD_LEFT       = 0
WORLD_RIGHT      = 4096
CAMERA_MAX_X     = (WORLD_RIGHT - 256)


CAMERA_SCROLL_RIGHT_EDGE = 140
CAMERA_SCROLL_LEFT_EDGE  = 80

; --- Projéteis de Inimigos (Balão do PennyCrab) ---
ENEMY_BULLET_INACTIVE = 0
ENEMY_BULLET_ACTIVE   = 1

BALLOON_TILE_BIG        = $0E
BALLOON_TILE_SMALL      = $2E

BALLOON_ATTR_BOT_NORMAL = $31
BALLOON_ATTR_TOP_VFLIP  = $B1
BALLOON_ATTR_BOT_HFLIP  = $71
BALLOON_ATTR_TOP_HVFLIP = $F1

; --- Flags de Drop no Byte 5 do Stage Script (Bits 5-6 de Enemy_Type) ---
ENEMY_DROP_NONE        = $00
ENEMY_DROP_POWERUP     = $20
ENEMY_DROP_COLLECTIBLE = $40
ENEMY_DROP_SUPER       = $60
ENEMY_DROP_MASK        = $60

; --- Valores internos de MeleeCrabStruct::Drop_Type ---
DROP_TYPE_NONE         = 0
DROP_TYPE_POWERUP      = 1
DROP_TYPE_COLLECTIBLE  = 2
DROP_TYPE_SUPER        = 3

; --- Estados e Pool do Special Item ---
SPECIAL_ITEM_INACTIVE   = 0
SPECIAL_ITEM_ACTIVE     = 1
SPECIAL_ITEM_POOL_COUNT = 2

ITEM_LIFETIME_TICKS = 150
ITEM_BLINK_TICKS    = 30

; --- Constantes dos 9 Colecionáveis da Campanha ---
COLLECTIBLE_MAX_COUNT = 9
COLLECTIBLE_ALL_MASK  = $01FF

HERO_SUPER_MAX    = 11
HERO_SUPER_DAMAGE = 10

; --- IDs de Legendas da Britney (Go_Quote_Mode / Comando $1000 do Diretor) ---
QUOTE_GIMME_MORE     = 0
QUOTE_TECHNO_PARTY   = 1
QUOTE_TUT_MOVE_ATK   = 2
QUOTE_TUT_DEFEND     = 3
QUOTE_TUT_DODGE      = 4
QUOTE_TUT_CONTAINER  = 5
QUOTE_TUT_SUPER      = 6






; =============================================================================
; DEFINIÇÕES DE ESTRUTURAS DE DADOS (WRAM TABLES)
; =============================================================================

.struct BigHeroStruct
    X_Pos               .word
    Y_Pos               .byte
    Tile_Count          .byte
    Anim_Timer          .byte
    Anim_Frame          .byte
    Facing              .byte
    Hurtbox_Active      .byte
    Hurtbox_X1          .word
    Hurtbox_X2          .word
    Hurtbox_Y1          .byte
    Hurtbox_Y2          .byte
    HurtTimer           .byte
    Current_Weapon_ID   .byte
    HP                  .byte
    Max_HP              .byte
    State               .byte
    Dying_Timer         .byte
    Dying_Anim_Timer    .byte
    Dying_Anim_Frame    .byte
    Dodge_Timer         .byte
    Dodge_Cooldown      .byte
    Consecutive_Hits    .byte
    SuperKnock_Timer    .byte
    SuperKnock_Dir      .byte
    Z_Pos               .byte
    Super_Meter         .byte
.endstruct

.struct MediumCrabStruct
    X_Pos           .word
    Y_Pos           .byte
    Base_Ground_Y   .byte
    Vel_Y           .byte
    State           .byte
    Dying_Timer     .byte
.endstruct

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
    Dying_Timer          .byte   
    Dying_Anim_Timer     .byte   
    Dying_Anim_Frame     .byte    
    Resting_Timer        .byte 
    Hitbox_Active        .byte   
    Hitbox_X1            .word   
    Hitbox_X2            .word   
    Hitbox_Y1            .byte   
    Hitbox_Y2            .byte 
    Hurtbox_X1           .word   
    Hurtbox_X2           .word   
    Hurtbox_Y1           .byte   
    Hurtbox_Y2           .byte 
    HurtTimer            .byte
    Enemy_Type           .byte  
    Attack_Sector        .byte
    Target_Attack_X      .word
    Target_Attack_Y      .byte
    HP                   .byte
    Max_HP               .byte
    Trigger_Cam_X        .word
    Spawn_Delay          .byte
    Base_Ground_Y        .byte
    Spawn_Vel_Y          .byte
    Spawn_Anim_Timer     .byte
    Hit_Combo_Count      .byte
    Knockback_Vel_X      .byte
    Drop_Type            .byte
    Collectible_ID       .byte
.endstruct

.struct EnemyBulletStruct
    Active      .byte
    X_Pos       .word
    Y_Pos       .byte
    Speed_X     .byte
    Speed_Y     .byte
    Life_Timer  .byte
    Hitbox_X1   .word
    Hitbox_X2   .word
    Hitbox_Y1   .byte
    Hitbox_Y2   .byte
.endstruct

.struct WeaponStruct
    Active          .byte
    Weapon_ID       .byte
    Tile_ID         .byte
    Tile_Size       .byte
    X_Pos           .word   
    Y_Pos           .byte   
    Speed_X         .byte
    Speed_Y         .byte
    Target_Y        .byte
    Melee_Timer     .byte
    Melee_Frame     .byte
    Anim_Variation  .byte
    Hitbox_Active   .byte
    Hitbox_X1       .word
    Hitbox_X2       .word
    Hitbox_Y1       .byte
    Hitbox_Y2       .byte
.endstruct

.struct BulletStruct
    Active      .byte
    Tile_ID     .byte
    X_Pos       .word   
    Y_Pos       .byte   
    Speed_X     .byte
.endstruct

.struct SpecialItemStruct
    Active          .byte
    Tile_ID         .byte
    Tile_Size       .byte
    X_Pos           .word
    Y_Pos           .byte
    Base_Ground_Y   .byte
    Vel_Y           .byte
    Type            .byte
    Life_Timer      .byte
    Collectible_ID  .byte
.endstruct

.struct ChemicalBossStruct
    State           .byte   ; +0: BOSS_STATE_*
    Side            .byte   ; +1: 0 = Esquerdo, 1 = Direito
    HP              .byte   ; +2: Vida atual (20..0)
    Hurt_Timer      .byte   ; +3: Timer de piscada
    X_Pos           .word   ; +4: Posição X (canto sup-esq do robô 64x128)
    Y_Pos           .word   ; +6: Posição Y (canto sup-esq do robô 64x128)
    State_Timer     .word   ; +8: Contador de frames
    Anim_Timer      .byte   ; +10: Timer da troca de pernas
    Anim_Frame      .byte   ; +11: 0 = Perna Dir levantada, 1 = Perna Esq levantada
    Reserved        .res 20 ; +12..31: Padding para 32 bytes
.endstruct


.endif
