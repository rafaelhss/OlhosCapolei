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


STATE_DYING     = 4
STATE_DEAD      = 5

STATE_SPAWNING = 6
STATE_PRE_SPAWN = 7

STATE_DODGING   = 8    ; Estrela / Evasão acrobática do hero




BULLET_STATE_INACTIVE = 0
BULLET_STATE_ACTIVE = 1

BULLET_SPEED = $07

BULLET_POOL_COUNT     = 2

WEAPON_STATE_EQUIPPED = 0  ; Coletada, colada na mão do herói
WEAPON_STATE_GROUND   = 1  ; Esperando no chão para ser coletada
WEAPON_STATE_THROWN   = 2  ; Voando pelo ar em parábola
WEAPON_STATE_INACTIVE = 3

WEAPON_POOL_COUNT     = 5



;- tipos de inimigo
ENEMY_TYPE_VADER  = 0 ; dhart VaderCrab
ENEMY_TYPE_RAPA   = 1 ; Rapa nui crab
ENEMY_TYPE_DENGUE = 2 ; Dengue crab
ENEMY_TYPE_PENNY = 3 ; Pennywise crab
ENEMY_TYPE_DENGUE_FLYING = 4 ; Dengue crab voador (cai para ENEMY_TYPE_DENGUE no 1º hit)


ENEMY_BULLET_POOL_COUNT = 2
ENEMY_BULLET_MISSILE = 2        ; Projétil rápido em linha reta (DengueFlying)

FLYING_ALTITUDE          = 48 ; Altura visual do voo acima do plano do chão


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



MEDIUM_CRAB_POOL_COUNT = 4


; =============================================================================
; MAPA CENTRALIZADO DE ALOCAÇÃO DA DIRECT PAGE (DP MEMORY LAYOUT)
; =============================================================================
.INCLUDE "DirectPage.inc"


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


SWARM_TOP_Y             = 143    ; Topo da rua onde eles brotam
SWARM_COUNT             = 16    ; Quantidade simultânea de mini crabs



WORLD_LEFT       = 0
WORLD_RIGHT      = 2048
CAMERA_MAX_X     = (WORLD_RIGHT - 256)  ; 1792 ($0700) - limite máximo da borda esquerda da tela

; Zonas mortas da tela para empurrar a câmera (em coordenadas de tela 0..255)
CAMERA_SCROLL_RIGHT_EDGE = 140          ; Se o herói passar de X=140 na tela, câmera avança
CAMERA_SCROLL_LEFT_EDGE  = 80           ; Se o herói recuar abaixo de X=80 na tela, câmera recua


; --- Projéteis de Inimigos (Balão do PennyCrab) ---
ENEMY_BULLET_INACTIVE = 0
ENEMY_BULLET_ACTIVE   = 1

BALLOON_TILE_BIG        = $0E   ; Parte maior inferior (lado redondo)
BALLOON_TILE_SMALL      = $2E   ; Parte menor inferior (lado do bico)

BALLOON_ATTR_BOT_NORMAL = $31   ; Paleta 0, Prioridade 3, Página 1, Sem Flip
BALLOON_ATTR_TOP_VFLIP  = $B1   ; + V-Flip ($80) -> forma a metade superior!
BALLOON_ATTR_BOT_HFLIP  = $71   ; + H-Flip ($40) -> quando voa para a esquerda
BALLOON_ATTR_TOP_HVFLIP = $F1   ; + H-Flip ($40) + V-Flip ($80)



; --- Flags de Drop no Byte 5 do Stage Script (Bits 5-6 de Enemy_Type) ---
ENEMY_DROP_NONE        = $00
ENEMY_DROP_POWERUP     = $20    ; Bit 5 = Dropa Power-up de HP
ENEMY_DROP_COLLECTIBLE = $40    ; Bit 6 = Dropa Colecionável
ENEMY_DROP_SUPER       = $60    ; Bits 5+6 = Dropa Orbe/Item de Super (+1 na barra)
ENEMY_DROP_MASK        = $60

; --- Valores internos de MeleeCrabStruct::Drop_Type ---
DROP_TYPE_NONE         = 0
DROP_TYPE_POWERUP      = 1
DROP_TYPE_COLLECTIBLE  = 2
DROP_TYPE_SUPER        = 3



; --- Estados e Pool do Special Item ---
SPECIAL_ITEM_INACTIVE  = 0
SPECIAL_ITEM_ACTIVE    = 1
SPECIAL_ITEM_POOL_COUNT = 2

ITEM_LIFETIME_TICKS = 150       ; 150 * 4 frames = 600 frames (10 segundos a 60fps)
ITEM_BLINK_TICKS    = 30        ; Ultimos 30 * 4 frames = 120 frames (2 segundos) piscando


; --- Constantes dos 9 Colecionáveis da Campanha ---
COLLECTIBLE_MAX_COUNT = 9
COLLECTIBLE_ALL_MASK  = $01FF       ; Bits 0..8 ativos (todos os 9 coletados)

HERO_SUPER_MAX   = 11            ; 11 blocos na barra de Super (estilo Street Fighter)
HERO_SUPER_DAMAGE = 10          ; Dano em área aplicado a todos os inimigos ativos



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
    Consecutive_Hits    .byte   ; Conta hits seguidos sofridos sem acertar inimigos (0..3)
    SuperKnock_Timer    .byte   ; Timer do deslize de 80px (16 frames * 5 px)
    SuperKnock_Dir      .byte   ; 0 = Empurra p/ Direita (+5px), 1 = Empurra p/ Esquerda (-5px)
    Z_Pos               .byte   ; Altura vertical em relação ao chão (0 = no chão, >0 = no ar) usada pro superknockback
    Super_Meter         .byte   ; 0 a 8 (8 = Super pronto para X + Y)

.endstruct





.struct MediumCrabStruct
    X_Pos           .word   ; Posição X no mundo (0..2048)
    Y_Pos           .byte   ; Posição Y atual (linha dos pés no ar)
    Base_Ground_Y   .byte   ; Linha Y do chão onde o crab quica
    Vel_Y           .byte   ; Velocidade vertical com sinal (-8..+8)
    State           .byte   ; STATE_WALKING (ativo), STATE_DYING, STATE_DEAD
    Dying_Timer     .byte   ; Timer de piscada ao morrer (0..20)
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
    Hit_Combo_Count     .byte   ; Conta pancadas consecutivas (1..4)
    Knockback_Vel_X     .byte   ; Velocidade por frame durante arremesso (ex: +5 ou -5)

    Drop_Type           .byte   ; 0 = Nenhum, 1 = PowerUp (HP), 2 = Colecionável
    Collectible_ID      .byte   ; ID do colecionável (0 a 8) quando Drop_Type == 2


.endstruct

.struct EnemyBulletStruct
    Active      .byte   ; 0 = Inativo, 1 = Voando
    X_Pos       .word   ; Posição X no mundo (canto superior esquerdo do balão)
    Y_Pos       .byte   ; Posição Y no mundo
    Speed_X     .byte   ; Velocidade horizontal com sinal (ex: +2 ou -2)
    Speed_Y     .byte   ; Velocidade vertical com sinal (-1, 0, +1)
    Life_Timer  .byte   ; Contador regressivo (ex: 64 -> 0) que controla o tamanho (murchar)
    Hitbox_X1   .word
    Hitbox_X2   .word
    Hitbox_Y1   .byte
    Hitbox_Y2   .byte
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

.struct SpecialItemStruct
    Active          .byte   ; 0 = Inativo, 1 = Ativo
    Tile_ID         .byte   ; Tile base ($84 para PowerUp)
    Tile_Size       .byte   ; 1 = 16x16 (PowerUp), 4 = 32x32 em 4 blocos 16x16 (Colecionável)
    X_Pos           .word   ; Posição X fixa no mundo (não varia no bounce)
    Y_Pos           .byte   ; Posição Y atual
    Base_Ground_Y   .byte   ; Y do chão onde o item para de quicar
    Vel_Y           .byte   ; Velocidade vertical com sinal (- = sobe, + = desce)
    Type            .byte   ; 0 = Power-up (HP), 1 = Colecionável
    Life_Timer      .byte   ; Tempo restante em unidades de 4 frames (150 = 600 frames = 10s)
    Collectible_ID      .byte   ; ID do colecionável (0 a 8) -> define a paleta na OAM

.endstruct


.endif
