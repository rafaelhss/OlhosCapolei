---
layout: post
title: "Sanitização de Estados na IA e Restrições de Indexação por Y no 65816"
date: 2026-11-08
categories: snes 65816
---

Após o primeiro ciclo de ataque, os inimigos passavam a causar dano prematuramente logo no segundo frame de preparação e interrompiam a animação, alternando entre golpes normais e golpes bugados. Além disso, durante a refatoração modular da IA, o montador `ca65` acusou erro de sintaxe ao tentar decrementar timers diretamente na memória.

O bug de dano prematuro ocorria porque a flag `Hitbox_Active` e os contadores de preparação não eram zerados de forma atômica no encerramento do golpe. Já o erro de compilação ocorreu porque a arquitetura 65816 não suporta instruções de modificação direta na memória (como `dec`, `inc` ou `stz`) indexadas pelo registrador `Y` em modo absoluto (`dec Absolute, y`).

```65816
        ; Forma válida no 65816 para decrementar memória indexada por Y
        lda a:VaderCrabStruct::Resting_Timer, y
        sec
        sbc #1
        sta a:VaderCrabStruct::Resting_Timer, y
```

Resolvemos o vazamento de estado zerando todas as flags de hitbox e timers de animação simultaneamente ao transicionar de `STATE_ATACKING` para `STATE_WALKING`, e substituímos todas as instruções ilegais indexadas por `Y` pelo padrão clássico de leitura para o Acumulador (`lda`), operação aritmética (`sec` / `sbc #1`) e gravação (`sta`).