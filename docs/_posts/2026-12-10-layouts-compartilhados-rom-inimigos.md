---
layout: post
title: "Compartilhamento de Matrizes de Sprites Idênticas na RODATA"
date: 2026-12-10
categories: snes 65816
---

Em `MeleeCrab.s`, cada arquétipo de inimigo possuía suas próprias matrizes de layout OAM para os estados de morte (`Dying0/1`) e surgimento no chão (`PreSpawning0/1`), e a tabela `Penny_Animation_Table` apontava diretamente para os rótulos do `RapaNuiCrab`. Isso gerava acoplamento entre inimigos e duplicava 8 matrizes de 64 bytes na ROM com exatamente os mesmos tiles (`$EE` e `$8C/$00`).

Na arquitetura 65816, as tabelas de animação em `RODATA` armazenam apenas ponteiros de 16 bits (`.word .loword(...)`) para os blocos de bytes de layout lidos pelo renderizador de sprites. Como os tiles de explosão e rachadura no solo são idênticos entre os inimigos, não há necessidade de replicar os mesmos bytes por arquétipo.

```65816
CommonCrab_Layout_Dying0:
.byte 0,  0,EMPTY_TILE,$31, 16,  0,$EE,$31, 32,  0,$EE,$31, 48,  0,EMPTY_TILE,$31
.byte 0, 16,EMPTY_TILE,$31, 16, 16,$EE,$31, 32, 16,$EE,$31, 48, 16,EMPTY_TILE,$31

Penny_Animation_Table:
.word .loword(CommonCrab_Layout_Dying0)
.word .loword(CommonCrab_Layout_Dying1)
```

Extraímos os 4 blocos idênticos para `CommonCrab_Layout_Dying0/1` e `CommonCrab_Layout_PreSpawning0/1`, atualizamos as tabelas de animação de todos os inimigos para apontar para esses rótulos compartilhados e removemos a tabela morta `Enemy_Master_Animation_Table`.

Com isso, economizamos 512 bytes de ROM e desacoplamos as animações do `PennyCrab` em relação ao `RapaNuiCrab`.

