.IFNDEF CHEMICAL_BOSS_INC
CHEMICAL_BOSS_INC = 1

BOSS_STATE_INACTIVE   = 0
BOSS_STATE_ENTERING   = 1   ; Caminha de fora da tela até o posto inicial
BOSS_STATE_IDLE_CORNER= 2   ; Parado no posto inicial (X = 0 ou X = 192)

BOSS_MAX_HP           = 20
BOSS_LEFT_START_X     = $FFC0 ; -64px (fora da borda esquerda)
BOSS_LEFT_POST_X      = 0     ; Posto esquerdo (0..63)
BOSS_RIGHT_START_X    = 256   ; +256px (fora da borda direita)
BOSS_RIGHT_POST_X     = 192   ; Posto direito (256 - 64 = 192..255)
BOSS_POST_Y           = 82    ; Pés apoiados na pista (82 + 128 = 210)

.global ChemicalBoss1
.global ChemicalBoss2

.global InitChemicalBosses
.global UpdateChemicalBosses
.global DrawChemicalBosses

.endif
