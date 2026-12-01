---
layout: post
title: "Restrição de Endereçamento Indexado com Registrador Y em INC, DEC e STZ"
date: 2026-11-26
categories: snes 65816
---

Ao escrever as rotinas de atualização de estado do inimigo usando o registrador `Y` como ponteiro para a struct (`MeleeCrabStruct`), o assembler `ca65` rejeitou instruções como `dec a:MeleeCrabStruct::Spawn_Delay, y`, `inc` e `stz` com o erro `Illegal addressing mode`.

Na arquitetura do processador 65816, as instruções de modificação direta na memória (`INC`, `DEC` e `STZ`) suportam apenas endereçamento indexado com o registrador `X` (como `addr, x`), nunca com o registrador `Y`.

```65816
; Em vez de dec/stz com , y:
lda a:MeleeCrabStruct::Spawn_Delay, y
sec
sbc #1
sta a:MeleeCrabStruct::Spawn_Delay, y
```

Substituímos todas as instruções `DEC`, `INC` e `STZ` indexadas por `, y` pelo padrão explícito de leitura no acumulador (`LDA`), operação aritmética (`ADC`/`SBC` ou `LDA #0`) e gravação (`STA`).

Regra de ouro: quando utilizar `Y` como índice de struct no 65816, passe os valores pelo acumulador `A` para incrementar, decrementar ou zerar campos na memória.