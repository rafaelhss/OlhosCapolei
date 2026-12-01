---
layout: post
title: "Depurando Structs na WRAM do Mesen: Memory Type, Little Endian e Sobrescrita de Instâncias"
date: 2026-11-13
categories: snes 65816
---

Ao tentar inspecionar os valores de 16 bits de `X_Pos` e `Target_Attack_X` gravados na Zero Page (`$55` e `$58`) durante a execução de `MeleeCrab.s`, encontramos dois obstáculos na depuração: primeiro, os valores não apareciam na janela inicial do Memory Viewer do Mesen; segundo, após localizar os bytes, os endereços pareciam conter dados contraditórios entre os ramos `@WalkRight` e `@WalkLeft`, além de um inimigo parar 4 pixels antes do alvo (`$64` vs `$68`).

A primeira causa era a visualização incorreta no emulador: o Memory Viewer estava configurado para exibir `OAM (Sprites)` em vez de `Work RAM (WRAM)`, onde a Zero Page (`$0000`–`$00FF`) reside. A segunda causa estava na execução sequencial de múltiplas instâncias de inimigos (`VaderCrab`, `DengueCrab` e `RapaNuiCrab`) no mesmo frame. Como todos executavam a mesma rotina compartilhada, cada instância sobrescrevia os mesmos endereços fixos (`$55` e `$65`) no mesmo ciclo, misturando estados de inimigos andando para a esquerda com inimigos andando para a direita. Além disso, o aparente travamento 4 pixels antes do alvo era causado pela zona de ataque (`ENEMY_ATTACK_DISTANCE = 4`), que interrompe a caminhada via `bcc @PertoNoX` assim que a distância absoluta fica menor que 4 pixels.

```65816
        cpy #.loword(VaderCrab)             ; Filtra apenas a instância do VaderCrab
        bne @SkipDebug
        lda a:MeleeCrabStruct::X_Pos, y
        sta a:$55                           ; Grava X_Pos (Little Endian em $55-$56)
        lda a:MeleeCrabStruct::Target_Attack_X, y
        sta a:$58                           ; Grava Target_Attack_X (Little Endian em $58-$59)
@SkipDebug:
```

Para isolar corretamente os dados na WRAM, mudamos o seletor `Memory Type` do Mesen para `Work RAM`, lemos os pares de bytes no formato Little Endian (ex.: `64 00` correspondendo a `\$0064` = `100`) e adicionamos um filtro pelo ponteiro da struct (`cpy #.loword(VaderCrab)`) antes de gravar nos endereços de debug.

Ao depurar rotinas compartilhadas por várias entidades no SNES, nunca grave variáveis de diagnóstico em endereços fixos sem filtrar a instância pelo registrador de índice (`X` ou `Y`), caso contrário o último objeto processado no frame mascarará o estado dos anteriores.