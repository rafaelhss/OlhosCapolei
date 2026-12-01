---
layout: post
title: "Configurando V-Flip na OAM e sorteio com máscaras de bits e hardware counters"


date: 2026-11-03
categories: snes 65816

Precisávamos inverter sprites verticalmente na OAM, sortear variações de animação entre 0..1, 0..2 e 0..3 com a rotina rand, e evitar que a cor de fundo sorteada no boot em Init.s fosse sempre idêntica.
Nos atributos da OAM do SNES, o V-Flip corresponde ao Bit 7 ($80), que somado ao atributo base $30 resulta em $B0 (e $F0 quando combinado com H-Flip $40). Para o RNG, and #$10 isolava o Bit 4 (gerando 0 ou 16) em vez do Bit 0 (and #$01), e chamar rand no boot antes de qualquer interação humana sempre lia a mesma semente determinística.

```65816
; Sorteio de 0, 1 ou 2 por rejeição:
@RolarDado:
        jsr rand
        and #$03                ; Isola bits 0 e 1 (valores 0, 1, 2 ou 3)
        cmp #3
        beq @RolarDado          ; Rejeita 3 para manter intervalo [0..2]

; Ruído de hardware no boot (Init.s):
        lda STAT78              ; Trava contadores internos da PPU
        lda OPHCT               ; Contador horizontal de feixe
        eor OPVCT               ; Mistura com contador vertical

```

Ajustamos os atributos estáticos para $B0, corrigimos as máscaras binárias para and #$01 (faixa 0-1) e and #$03 com rejeição de 3 (faixa 0-2), e combinamos OPHCT com OPVCT para variar a cor inicial da CGRAM a cada boot.