; =============================================================================
; SkyMiniCrab.inc - Constantes e prototipos dos MiniCrabs da Fase 3 (ROM4)
; =============================================================================
.ifndef SKYMINICRAB_INC
SKYMINICRAB_INC = 1

.include "SkyArena.inc"

SKY_MAX_CRABS        = 4                ; Maximo de MiniCrabs simultaneos
SKY_CRAB_WIDTH       = 32
SKY_CRAB_HEIGHT      = 19               ; 16px corpo + 3px deslocamento da cabeca
SKY_CRAB_MIN_X       = SKY_PLAYFIELD_MIN_X                      ; 40
SKY_CRAB_MAX_X       = (SKY_PLAYFIELD_MAX_X - SKY_CRAB_WIDTH)   ; 184
SKY_CRAB_SPAWN_Y     = 224              ; Surge logo abaixo da base da tela
SKY_CRAB_DESPAWN_Y   = 232              ; Acima disso (apos wrap 0->255) desativa
SKY_CRAB_SPAWN_RATE  = 45               ; Intervalo entre spawns (frames)

.global SkyMiniCrab_Init
.global SkyMiniCrab_Update
.global SkyMiniCrab_Draw
.global SkyArena_UpdateGameOver

.endif
