.IFNDEF DIRECT_PAGE_INC
DIRECT_PAGE_INC = 1

; =============================================================================
;   ALOCAÇÃO AUTOMÁTICA E SEM COLISÕES DA DIRECT PAGE ($0000 - $00FF)
;   Cada campo avança o offset automaticamente pelo tamanho exato (.byte/.word).
; =============================================================================
.struct DirectPageMap
    ; --- Zona Volátil Geral (Rascunhos Rápidos da CPU) ---
    TEMP_00                 .byte   ; $00
    TEMP_01                 .byte   ; $01
    TEMP_02                 .byte   ; $02
    TEMP_03                 .byte   ; $03
    TEMP_04                 .byte   ; $04 (livre e reservado!)
    TEMP_CALC               .byte   ; $05
    TEMP_06_WORD            .word   ; $06-$07
    TEMP_07_BYTE            .byte   ; $08
    TEMP_PAD_09             .byte   ; $09

    ; --- Subsistema do Herói (BigHero.s) ---
    HERO_LAYOUT_PTR         .word   ; $0A-$0B
    HERO_OAM_BACKUP         .word   ; $0C-$0D

    ; --- Subsistema de Armas e Projéteis (Weapon.s / Bullet.s) ---
    WEAPON_TILE_TMP         .word   ; $0E-$0F
    WEAPON_OAM_BACKUP       .word   ; $10-$11
    WEAPON_POOL_PTR         .word   ; $12-$13

    ; --- Subsistema de Inimigos e IA (MeleeCrab.s / EnemyAI.s / Collision.s) ---
    VADER_LAYOUT_PTR        .faraddr ; $14-$16 (3 bytes)
    ENEMY_STRUCT_PTR        .faraddr ; $17-$19 (3 bytes)
    ENEMY_X                 .word   ; $1A-$1B
    ENEMY_Y                 .word   ; $1C-$1D
    ENEMY_FACING            .word   ; $1E-$1F

    MELEE_CRAB_LAYOUT_PTR   .faraddr ; $20-$22 (3 bytes)
    MELEE_CRAB_STRUCT_PTR   .faraddr ; $23-$25 (3 bytes)
    MELEE_CRAB_X            .word   ; $26-$27
    MELEE_CRAB_Y            .word   ; $28-$29
    MELEE_CRAB_FACING       .word   ; $2A-$2B

    HERO_CENTER_X           .word   ; $2C-$2D
    HERO_CENTER_Y           .word   ; $2E-$2F

    ; --- Temporários Auxiliares de Renderização e IA ---
    TEMP_07                 .word   ; $30-$31
    TEMP_08                 .word   ; $32-$33
    TEMP_09                 .word   ; $34-$35
    ENEMY_DRAW_X            .word   ; $36-$37
    ENEMY_DRAW_Y            .word   ; $38-$39
    TEMP_10                 .word   ; $3A-$3B

    ; --- Cálculos de Setor e Posicionamento Tático (EnemyAI.s) ---
    CALC_1                  .word   ; $3C-$3D (agora isolado de TEMP_10!)
    CALC_2                  .word   ; $3E-$3F
    CALC_3                  .word   ; $40-$41
    CALC_4                  .word   ; $42-$43
    ROLE_COUNTER            .byte   ; $44
    ROLE0_SIDE              .byte   ; $45
    ROLE2_SIDE              .byte   ; $46
    CURRENT_SIDE            .byte   ; $47
.endstruct

; Exporta os símbolos exatos já usados em todo o código-fonte:
DP_TEMP_00                  = DirectPageMap::TEMP_00
DP_TEMP_01                  = DirectPageMap::TEMP_01
DP_TEMP_02                  = DirectPageMap::TEMP_02
DP_TEMP_03                  = DirectPageMap::TEMP_03
DP_TEMP_04                  = DirectPageMap::TEMP_04
DP_TEMP_CALC                = DirectPageMap::TEMP_CALC
DP_TEMP_06_WORD             = DirectPageMap::TEMP_06_WORD
DP_TEMP_07_BYTE             = DirectPageMap::TEMP_07_BYTE

DP_HERO_LAYOUT_PTR          = DirectPageMap::HERO_LAYOUT_PTR
DP_HERO_OAM_BACKUP          = DirectPageMap::HERO_OAM_BACKUP

DP_WEAPON_TILE_TMP          = DirectPageMap::WEAPON_TILE_TMP
DP_WEAPON_OAM_BACKUP        = DirectPageMap::WEAPON_OAM_BACKUP
DP_WEAPON_POOL_PTR          = DirectPageMap::WEAPON_POOL_PTR

DP_VADER_LAYOUT_PTR         = DirectPageMap::VADER_LAYOUT_PTR
DP_ENEMY_STRUCT_PTR         = DirectPageMap::ENEMY_STRUCT_PTR
DP_ENEMY_X                  = DirectPageMap::ENEMY_X
DP_ENEMY_Y                  = DirectPageMap::ENEMY_Y
DP_ENEMY_FACING             = DirectPageMap::ENEMY_FACING

DP_MELEE_CRAB_LAYOUT_PTR    = DirectPageMap::MELEE_CRAB_LAYOUT_PTR
DP_MELEE_CRAB_STRUCT_PTR    = DirectPageMap::MELEE_CRAB_STRUCT_PTR
DP_MELEE_CRAB_X             = DirectPageMap::MELEE_CRAB_X
DP_MELEE_CRAB_Y             = DirectPageMap::MELEE_CRAB_Y
DP_MELEE_CRAB_FACING        = DirectPageMap::MELEE_CRAB_FACING

DP_HERO_CENTER_X            = DirectPageMap::HERO_CENTER_X
DP_HERO_CENTER_Y            = DirectPageMap::HERO_CENTER_Y

DP_TEMP_07                  = DirectPageMap::TEMP_07
DP_TEMP_08                  = DirectPageMap::TEMP_08
DP_TEMP_09                  = DirectPageMap::TEMP_09
DP_ENEMY_DRAW_X             = DirectPageMap::ENEMY_DRAW_X
DP_ENEMY_DRAW_Y             = DirectPageMap::ENEMY_DRAW_Y
DP_TEMP_10                  = DirectPageMap::TEMP_10

Temp_Calc_1                 = DirectPageMap::CALC_1
Temp_Calc_2                 = DirectPageMap::CALC_2
Temp_Calc_3                 = DirectPageMap::CALC_3
Temp_Calc_4                 = DirectPageMap::CALC_4
AI_Role_Counter             = DirectPageMap::ROLE_COUNTER
AI_Role0_Side               = DirectPageMap::ROLE0_SIDE
AI_Role2_Side               = DirectPageMap::ROLE2_SIDE
AI_Current_Side             = DirectPageMap::CURRENT_SIDE

.endif
