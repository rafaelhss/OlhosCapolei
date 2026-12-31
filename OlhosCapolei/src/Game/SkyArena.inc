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
SKY_STAGE_FRAMES     = 3600             ; 60 segundos a 60 FPS

; --- Pontos de entrada no banco ROM4 (chamar via JSL) ---
.global SkyArena_Init
.global SkyArena_Update

.endif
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
SKY_STAGE_FRAMES     = 3600             ; 60 segundos a 60 FPS

; --- Pontos de entrada no banco ROM4 (chamar via JSL) ---
.global SkyArena_Init
.global SkyArena_Update

; --- Sub-rotinas internas do banco ROM4 (chamar via JSR dentro de ROM4) ---
.global SkyMiniHero_Init
.global SkyMiniHero_Update
.global SkyMiniHero_Draw

.endif
