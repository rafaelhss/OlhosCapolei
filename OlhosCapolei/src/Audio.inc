; ============================================================================
; Audio.inc - Constantes e API de Áudio (SNESMOD) para OlhosCapolei
; ============================================================================

; IDs dos Efeitos Sonoros (Ordem em que são registrados via spcLoadEffect)
SFX_WATER_SHOT        = 0
SFX_TOING             = 1
SFX_STONE_HIT         = 2
SFX_WOOD_HIT          = 3
SFX_IRON_HIT          = 4
SFX_LIGHTSABER_SWOOSH = 5

; Funções Públicas (Preservam .a8 e .i16)
.global InitAudio
.global PlaySFX
.global UpdateAudio
