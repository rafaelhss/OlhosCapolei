.IFNDEF SKY_MINI_HERO_INC
SKY_MINI_HERO_INC = 1

; --- Mini Hero (16x32) ---
SKY_HERO_WIDTH       = 32
SKY_HERO_HEIGHT      = 16
SKY_HERO_MIN_X       = SKY_PLAYFIELD_MIN_X                      ; 40
SKY_HERO_MAX_X       = (SKY_PLAYFIELD_MAX_X - SKY_HERO_WIDTH)   ; 184
SKY_HERO_START_X     = 112
SKY_HERO_START_Y     = 56
SKY_HERO_SPEED_X     = 2

SKY_HERO_POSE_NORMAL = 0                ; Tiles $00/$02
SKY_HERO_POSE_BRAKE  = 1                ; Tiles $04/$06 (Botao X / Pouso)
SKY_HERO_POSE_DIVE   = 2                ; Tiles $08/$0A (Botao A)

SKY_HERO_LAND_Y      = 176              ; Posicao Y final do pouso no chao

.global SkyHero_X
.global SkyHero_Y
.global SkyHero_Pose
.global SkyMiniHero_TakeDamage


.endif
