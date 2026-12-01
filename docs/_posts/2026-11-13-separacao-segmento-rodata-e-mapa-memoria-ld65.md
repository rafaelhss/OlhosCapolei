---
layout: post
title: "Isolamento de Dados com RODATA e Mapeamento de Memória no ld65"
date: 2026-11-13
categories: snes 65816
---

Antes de expandir o eixo horizontal da fase para 2048 pixels, o código executável e as tabelas de leitura (layouts de animação, tabelas de boot de armas e inimigos) estavam misturados dentro do segmento `CODE`, enquanto uma rotina de código havia sido gravada dentro de `SPRITEDATA`. Sem visibilidade do espaço ocupado no banco `ROM0` (limitado pelo `HEADER` em `$00FFC0`), havia risco de colisão de memória ou execução acidental de dados.

Na arquitetura LoROM do SNES, o banco `ROM0` possui `$7FC0` bytes úteis entre `$008000` e `$00FFC0`. Além disso, diretivas como `align = $100` nos segmentos de ROM do `MemoryMap.cfg` forçavam o linker `ld65` a desperdiçar centenas de bytes em lacunas de alinhamento desnecessárias, já que instruções e transferências no 65816 operam em qualquer endereço byte-alinhado.

```65816
.segment "RODATA"
Table_Init_Weapons:
    .byte WEAPON_STATE_GROUND, WEAPON_ID_ROCK, $6D, $01
    .word $00AA
    .byte (SCREEN_BOTTOM / 4)

.segment "CODE"
.proc InitDemo
```

Adicionamos a flag `-m ${CMAKE_BINARY_DIR}/mapa.txt` na regra `CMAKE_CA65816_LINK_EXECUTABLE` da toolchain CMake para inspecionar o `Segment list:` a cada build. Declaramos o segmento `RODATA` em `ROM0` sem `align = $100` e isolamos todas as matrizes e tabelas dos arquivos `.s` abaixo de `.segment "RODATA"`, retomando `.segment "CODE"` antes das rotinas `.proc`.

Regra de ouro: no montador `ca65`, não existe `.endsegment`; a diretiva `.segment` funciona como uma chave global que permanece ativa até a próxima mudança explícita de segmento.