.p816
.a8
.i16

.export SNESMOD_SPC, SNESMOD_SPC_END
.export SOUNDBANK_DATA

.segment "AUDIODATA"

; 1. Soundbank DEVE ficar no inicio exato do banco ($03:8000),
; pois os ponteiros internos gerados pelo smconv partem de $8000!
SOUNDBANK_DATA:
    .incbin "sons/soundbank.smbank"

; 2. Binario compilado do driver SPC700 (SNESMOD) logo apos o soundbank
SNESMOD_SPC:
    .incbin "sons/snesmod_driver.bin"
SNESMOD_SPC_END:
