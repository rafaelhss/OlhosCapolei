---
layout: post
title: "Implementação de RNG LFSR de 16 bits com Chaveamento Dinâmico de Acumulador"
date: 2026-10-24
categories: snes 65816
---

Para alimentar a aleatoriedade do jogo em `src/common/Util.s`, precisamos implementar um gerador de números pseudoaleatórios (RNG) utilizando uma semente de 2 bytes (`rng_seed`) isolada no segmento BSS, mantendo o padrão global do sistema de acumulador em 8 bits (`.a8`).

O processamento matemático de um algoritmo LFSR (Linear Feedback Shift Register) de 16 bits exige operações nativas de largura de palavra completa no acumulador, o que entra em conflito com o modo `.a8` padrão utilizado pelo restante da engine.

```65816
; Chaveia temporariamente o acumulador para 16 bits
rep #$20
.a16

; Processamento matemático do LFSR de 16 bits na rng_seed...

; Restaura o acumulador para 8 bits antes de retornar
sep #$20
.a8
rts
```

A solução consolidada consistiu em isolar o cálculo matemático dentro de um par chaveado com `REP #$20` e diretiva `.a16` para executar o deslocamento de 16 bits, restaurando imediatamente o estado original via `SEP #$20` e `.a8` ao final da sub-rotina, além de injetar a semente inicial `#$ACE1` no boot através da rotina `InitRNG`.

Regra de ouro: sempre que chavear o tamanho do acumulador em sub-rotinas matemáticas no 65816, pareie as instruções `REP`/`SEP` com as diretivas `.a16`/`.a8` do `ca65` para manter o compilador sincronizado com o estado real do processador.