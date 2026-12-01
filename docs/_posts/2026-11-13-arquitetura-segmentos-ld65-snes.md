---
layout: post
title: "Isolando Código e Dados no Linker ld65 para Evitar Bugs de Alinhamento"
date: 2026-11-13
categories: snes 65816
---

Durante o desenvolvimento, uma simples troca de instrução (substituir um `bra` de 2 bytes por um `jmp` de 3 bytes) deslocava o endereço de tudo o que vinha abaixo na ROM, fazendo os tiles da tela piscarem de forma aleatória logo no boot ou quebrando rotinas dependendo se o endereço caía em número par ou ímpar.

A causa raiz estava na arquitetura do projeto: código e tabelas de dados estavam misturados no mesmo segmento `CODE`, o que fazia o crescimento de 1 byte no código empurrar tabelas de ponteiros e layouts na memória. Além disso, o arquivo `Assets.s` não declarava a diretiva `.p816` (fazendo o `ca65` compilar em modo 6502 de 8 bits) e mantinha a rotina `BuildTestBackgrounds` dentro do segmento de gráficos `SPRITEDATA` em vez de `CODE`.

```65816
; No arquivo de configuração do linker (.cfg):
SEGMENTS
{
    CODE:           load = ROM0, type = ro;
    RODATA:         load = ROM0, type = ro, align = $100;
    SPRITEDATA:     load = ROM1, type = ro, align = $100;
    HEADER:         load = ROM0, start = $00ffc0, type = ro;
    VECTOR:         load = ROM0, start = $00ffe4, type = ro;
    BSS:            load = GAMERAM, type = bss, optional = yes, align = $100;
}
```

Para blindar a ROM, criamos o segmento exclusivo `RODATA` alinhado em página (`align = $100`) para isolar todas as tabelas de layout e animação, movemos os arquivos gráficos e paletas (`SPRITEDATA`) para a `ROM1` (ganhando espaço livre na `ROM0`), adicionamos `.p816` no topo de `Assets.s` e explicitamos o escopo `: abs` nos `.import` da WRAM para eliminar ambiguidades de tamanho de operando no `ca65`.

Regra de ouro: nunca misture tabelas de dados dentro de `.segment "CODE"` nem confie no tamanho implícito de símbolos importados; mantenha `CODE`, `RODATA` e `SPRITEDATA` em segmentos separados.