---
layout: post
title: "Erro de Illegal Address Mode com DEC e STZ Indexados por Y no 65816"
date: 2026-11-01
categories: snes 65816
---

Durante a implementação da rotina temporal de combos na WRAM (`UpdateMeleeCombo`), tentar decrementar diretamente o campo de uma estrutura indexada pelo registrador Y usando `dec a:WeaponStruct::Melee_Timer, y` gerou um erro de *Illegal Address Mode* no compilador `ca65`.

Na arquitetura do processador 65816, instruções de modificação direta na memória como `DEC` e `STZ` não suportam o modo de endereçamento absoluto indexado por Y (`addr, Y`). Esse modo de indexação para escrita direta na RAM é restrito ao registrador X ou a operações que passam pelo acumulador.

```65816
; Carrega da WRAM para o acumulador (8-bit), decrementa e salva de volta
lda a:WeaponStruct::Melee_Timer, y
dec
sta a:WeaponStruct::Melee_Timer, y
```

A solução aplicada foi ler o valor da estrutura na WRAM para o acumulador de 8 bits usando o prefixo absoluto `a:`, executar o decremento diretamente no registrador A (`dec`) e gravar o resultado de volta na memória com `sta a:WeaponStruct::Melee_Timer, y`.

Regra de ouro: nunca utilize `DEC` ou `STZ` com indexação por Y em endereços absolutos da WRAM; sempre passe o dado pelo acumulador.