.IFNDEF ALTERN8_BOSS_INC
ALTERN8_BOSS_INC = 1

ALTERN8_BOSS_COUNT            = 8

ALTERN8_BOSS_STATE_INACTIVE   = 0
ALTERN8_BOSS_STATE_ENTERING   = 1   ; Caminha de fora da tela até o posto inicial
ALTERN8_BOSS_STATE_IDLE_CORNER= 2   ; Aguarda parado no posto inicial (X=0 ou X=208)
ALTERN8_BOSS_STATE_DYING      = 4   ; Explode em peças estilo LEGO (72 frames)
ALTERN8_BOSS_STATE_DEAD       = 5   ; Derrotado e fora de combate

ALTERN8_BOSS_MAX_HP           = 1
ALTERN8_BOSS_WIDTH            = 48    ; Nova largura (3 tiles de 16px)
ALTERN8_BOSS_HEIGHT           = 64    ; Altura mantida (4 tiles de 16px)

ALTERN8_BOSS_LEFT_START_X     = $FFD0 ; -48px (fora da borda esquerda)
ALTERN8_BOSS_LEFT_POST_X      = 0     ; Posto esquerdo (0..47)
ALTERN8_BOSS_RIGHT_START_X    = 256   ; +256px (fora da borda direita)
ALTERN8_BOSS_RIGHT_POST_X     = 208   ; Posto direito (256 - 48 = 208..255)
ALTERN8_BOSS_POST_Y           = 0     ; Y da caixa do topo
ALTERN8_BOSS_STACK_STEP_Y     = 56    ; Deslocamento vertical 3D entre caixas

ALTERN8_BOSS_DYING_DURATION   = 72
ALTERN8_BOSS_HURT_DURATION    = 24

.global Altern8Boss1
.global Altern8Boss2
.global Altern8Boss3
.global Altern8Boss4
.global Altern8Boss5
.global Altern8Boss6
.global Altern8Boss7
.global Altern8Boss8

.global InitAltern8Boss
.global UpdateAltern8Boss
.global DrawAltern8Boss
.global CheckAltern8BossCollisions

.endif
