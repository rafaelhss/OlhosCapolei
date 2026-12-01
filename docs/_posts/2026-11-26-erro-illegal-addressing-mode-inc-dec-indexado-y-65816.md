---
layout: post
title: "Resolvendo Illegal Addressing Mode ao Usar INC e DEC Indexados por Y no 65816"
date: 2026-11-26
categories: snes 65816
---

Ao tentar decrementar `Spawn_Delay` e incrementar `Anim_Timer` diretamente na struct do inimigo usando o registrador `Y` como índice (`dec a:MeleeCrabStruct::Spawn_Delay, y`), o `ca65` interrompeu a compilação com o erro `Error: Illegal addressing mode`.

Na arquitetura do processador 65816, as instruções de leitura-modificação-escrita na memória (`INC`, `DEC` e `STZ`) suportam apenas o modo de endereçamento indexado pelo registrador `X` (`addr, x`), não existindo instrução nativa na ISA para operar diretamente sobre endereços indexados por `Y` (`addr, y`). Além disso, dependendo do modo de sintaxe do `ca65`, `dec a` pode gerar conflito caso o operando explícito no acumulador não esteja habilitado.

```65816
; Decrementando campo indexado por Y sem usar DEC
    lda a:MeleeCrabStruct::Spawn_Delay, y
    beq @IniciarPulo
    sec
    sbc #$01
    sta a:MeleeCrabStruct::Spawn_Delay, y

; Incrementando campo indexado por Y sem usar INC
    lda a:MeleeCrabStruct::Anim_Timer, y
    clc
    adc #$01
    sta a:MeleeCrabStruct::Anim_Timer, y
```

Substituímos as operações diretas na memória pelo padrão clássico de carga no acumulador (`lda addr, y`), operação aritmética explícita (`sec` + `sbc #\$01` para decrementar e `clc` + `adc #\$01` para incrementar) e armazenamento de volta na struct (`sta addr, y`), preservando intacto o ponteiro base em `Y`.

Ao indexar structs na memória usando o registrador `Y` no 65816, nunca utilize `inc addr, y`, `dec addr, y` ou `stz addr, y`; realize a operação via acumulador com `clc`/`adc #\$01` ou `sec`/`sbc #\$01`.