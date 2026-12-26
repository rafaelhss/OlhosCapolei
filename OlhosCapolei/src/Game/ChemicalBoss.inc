.IFNDEF CHEMICAL_BOSS_INC
CHEMICAL_BOSS_INC = 1

BOSS_STATE_INACTIVE   = 0
BOSS_STATE_ENTERING   = 1   ; Caminha de fora da tela até o posto inicial
BOSS_STATE_IDLE_CORNER= 2   ; Recua / aguarda parado no posto inicial (X=0 ou X=192)
BOSS_STATE_CHASING    = 3   ; Persegue o herói dentro da sua metade da tela

BOSS_MAX_HP           = 1
BOSS_HALF_SPLIT_X     = 128 ; Divisão central da tela (0..127 Esq, 128..255 Dir)
BOSS_LEFT_START_X     = $FFC0 ; -64px (fora da borda esquerda)
BOSS_LEFT_POST_X      = 0     ; Posto esquerdo (0..63)
BOSS_RIGHT_START_X    = 256   ; +256px (fora da borda direita)
BOSS_RIGHT_POST_X     = 192   ; Posto direito (256 - 64 = 192..255)
BOSS_POST_Y           = 82    ; Y inicial (pés em 82 + 128 = 210)
BOSS_MIN_Y            = 20    ; Topo máximo da perseguição (pés em 64 + 128 = 192)
BOSS_MAX_Y            = 94    ; Base máxima da perseguição (pés em 94 + 128 = 222)


BOSS_DEFAULT_SPEED_SKIP = 2 ; Anda 2 frames e pausa 1 (~33% mais lento; 0 = velocidade total)

BOSS_STATE_DYING      = 4   ; Explode em peças estilo LEGO (72 frames)
BOSS_STATE_DEAD       = 5   ; Derrotado e fora de combate

BOSS_DYING_DURATION   = 72  ; Mesma duração da morte LEGO do MeleeCrab.s
BOSS_HURT_DURATION    = 24  ; Invulnerabilidade + piscada após levar pedrada


.global ChemicalBoss1
.global ChemicalBoss2

.global InitChemicalBosses
.global UpdateChemicalBosses
.global DrawChemicalBosses


.endif
