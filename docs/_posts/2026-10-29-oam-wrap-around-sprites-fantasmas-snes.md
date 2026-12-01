---
layout: post
title: "OAM Wrap-Around Vertical e Sprites Fantasmas em (0,0) no Hardware Real"
date: 2026-10-29
categories: snes 65816
---

Durante os testes em hardware real (Everdrive), um artefato gráfico referente ao Tile \$00 (a folha de sprites do VaderCrab mapeada na segunda página da VRAM em \$1000) ficava travado no canto superior esquerdo da tela na coordenada (0,0), mesmo quando o pool de projéteis estava inativo e zerado.

No Super Nintendo, zerar os bytes de um slot da OAM não oculta o sprite; apenas o posiciona na coordenada visível (0,0) com o Tile \$00 ativo. Além disso, expulsar sprites grandes (32x32) usando `Y = $E0` (224) provoca um efeito de wrap-around vertical na PPU real: ao somar a altura de 32 pixels à linha 224 (`224 + 32 = 256`), o topo do sprite vaza de volta para a linha `Y = 0` da tela.

```65816
; Limpeza atômica da Low OAM e High OAM no início do frame
ldx #0
:   stz a:OAMMIRROR, x       ; X = 0
    inx
    lda #$F0                ; Y = 240 (Fora da área visível mesmo para sprites 32x32)
    sta a:OAMMIRROR, x
    inx
    stz a:OAMMIRROR, x       ; Tile = 0
    inx
    stz a:OAMMIRROR, x       ; Attrs = 0
    inx
    cpx #512
    bcc :-
```

Para resolver o problema no hardware real, alteramos a rotina de limpeza da OAM no início do loop principal (`GameLoop`) e nas funções de inicialização para forçar `Y = $F0` (linha 240) nos slots inativos, além de zerar os 32 bytes finais da High OAM Table. Também garantimos que a limpeza das estruturas de armas ocorresse após a `InitDemo` no boot para não sobrescrever os valores de ocultação.

Regra de ouro: nunca use `Y = $00` para esconder sprites no SNES, e prefira `Y = $F0` em vez de `Y = $E0` sempre que utilizar sprites maiores que 16x16 para evitar wrap-around vertical na PPU.