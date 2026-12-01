---
layout: post
title: "Preservando ponteiros de structs ao reutilizar o registrador Y em loops de renderização"
date: 2026-11-30
categories: snes 65816
---

Durante o desenvolvimento da renderização condicional das asas dos inimigos voadores, a lógica responsável por checar o `Movement_Mode` do inimigo sempre falhava, impedindo que os sprites das asas fossem enviados para a `OAMMIRROR`.

O problema ocorria porque o registrador de índice `Y`, que inicialmente apontava para o endereço base da struct do inimigo na WRAM, era sobrescrito com `0` para percorrer os 64 bytes da matriz de layout do sprite (`RenderMeleeCrabSprites`). Ao final do loop, `Y` valia `64` (`$0040`), fazendo com que qualquer leitura indexada por `, y` acessasse lixo na Zero Page em vez dos campos da struct do inimigo.

```65816
; Salva o ponteiro da struct antes de reutilizar Y como contador de loop
        rep #$20
        .a16
        lda 3,s
        tay
        sty z:DP_ENEMY_STRUCT_PTR
        sep #$20
        .a8
```

Resolvemos o conflito salvando o ponteiro original de `Y` em uma variável dedicada na Zero Page (`z:DP_ENEMY_STRUCT_PTR`) no início de `DrawMeleeCrab`, além de usar `z:DP_TEMP_07` para fazer backup rápido do índice da matriz sempre que precisamos apontar `Y` temporariamente de volta para a struct do inimigo.

No 65816, onde os registradores de índice `X` e `Y` são escassos e frequentemente disputados entre ponteiros de entidades e contadores de loop, manter o ponteiro da entidade ativo salvo na Zero Page evita corrupção silenciosa de leitura de dados.