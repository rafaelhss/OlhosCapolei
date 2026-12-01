---
layout: post
title: "Corrigindo Range Error no ca65 ao Passar Endereços da WRAM"
date: 2026-10-21
categories: snes 65816
---

Ao compilar o `Main.s` com o montador ca65, a build falhou com múltiplos erros `Error: Range error (774 not in [0..255])` nas instruções de leitura do controle (`ldx #JOYHELD1`, `ldx #JOYTRIGGER1` e `ldx #JOYRAW1`) dentro do `GameLoop`.

O erro ocorreu devido ao uso indevido do prefixo de valor imediato (`#`) antes dos símbolos definidos no mapa de memória WRAM. Como `JOYHELD1` representa o endereço de memória `$0306` (774 em decimal), o `#` instruía o montador a tratar esse endereço de 16 bits como uma constante numérica imediata em um contexto que estourava o limite de 1 byte esperado.

```65816
        ; 1. INPUTS (Sem o '#' para referenciar o endereço real da WRAM)
        ldx JOYHELD1
        phx
        ldx JOYTRIGGER1
        phx
        ldx JOYRAW1
        phx
        jsr ReadJoypad1
```

Removemos o operador `#` das instruções `ldx` no `Main.s` e garantimos que `InitDemo` fosse executado uma única vez dentro de `StartGame` antes de entrar no `GameLoop`. Com os endereços de WRAM referenciados corretamente e os símbolos devidamente exportados entre os módulos, o `ld65` finalizou a linkagem da ROM sem erros.