
; =============================================================================
; SkyArena.inc - Definicoes e interfaces da Fase 3 (Queda Livre - ROM4)
; =============================================================================
.ifndef SKYARENA_INC
SKYARENA_INC = 1

; --- Limites da arena de queda livre (pixels na tela 256x224) ---
SKY_WALL_LEFT_TILES  = 5                ; 5 tiles * 8px = 40px (X: 0..39)
SKY_WALL_RIGHT_TILE  = 27               ; Coluna 27..31 = 40px (X: 216..255)
SKY_PLAYFIELD_MIN_X  = 40               ; Limite esquerdo jogavel (px)
SKY_PLAYFIELD_MAX_X  = 216              ; Limite direito jogavel (px)


; --- Duracao da fase ---
;SKY_STAGE_FRAMES     = 3600             ; 60 segundos a 60 FPS
SKY_STAGE_FRAMES     = 14400            ; Profundidade total (60s em velocidade normal 4px/frame)



; --- Estados da Fase 3 ---
SKY_STATE_FALLING    = 0                ; Queda livre ativa (3600 frames)
SKY_STATE_LANDING    = 1                ; Animacao de pouso no final
SKY_STATE_COMPLETE   = 2                ; Fase concluida

; --- Velocidades de queda (px/frame) ---
SKY_SCROLL_BG1_NORMAL = 4
SKY_SCROLL_BG2_NORMAL = 2

SKY_SCROLL_BG1_BRAKE  = 2               ; Segurando X
SKY_SCROLL_BG2_BRAKE  = 1

SKY_SCROLL_BG1_DIVE   = 8               ; Segurando A
SKY_SCROLL_BG2_DIVE   = 4

SKY_LANDING_SPEED_Y   = 3               ; Velocidade do heroi descendo ate o chao
SKY_LANDING_WAIT      = 90              ; 1.5s parado apos pousar


; --- Pontos de entrada no banco ROM4 (chamar via JSL) ---
.global SkyArena_Init
.global SkyArena_Update

; --- Sub-rotinas internas do banco ROM4 (chamar via JSR dentro de ROM4) ---
.global SkyMiniHero_Init
.global SkyMiniHero_Update
.global SkyMiniHero_Draw


.global Sky_BG1_Scroll_Y
.global Sky_BG2_Scroll_Y

.global SkyArena_UpdateGameOver


.endif
