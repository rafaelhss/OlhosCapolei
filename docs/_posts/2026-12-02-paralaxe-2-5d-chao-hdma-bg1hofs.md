---
layout: post
title: "Criando Profundidade 2.5D no Chão de Beat 'em Up com HDMA em BG1HOFS (\$210D)"
date: 2026-12-02
categories: snes 65816
---

No nosso beat 'em up em Mode 1, o cenário já tinha paralaxe básica entre planos (`BG1` a `1x` e `BG2` a `0.5x`), mas o chão no `BG1` se movia como um bloco rígido, deixando os tiles quadrados com aspecto 2D chapado e sem sensação de perspectiva.

A causa raiz é que um único valor em `BG1HOFS` (`$210D`) desloca todas as scanlines da camada na mesma velocidade. Para simular um plano de chão inclinado em 2.5D sem alterar o formato dos tilesets ou tilemaps exportados pelo YY-CHR, precisamos variar o scroll horizontal por faixas de scanlines a partir do meio-fio (`Y = 160` até `Y = 223`) usando o Canal 7 de HDMA no modo write-twice (`DMAP7 = $02`), calculando a tabela na WRAM fora do `NMIHandler` para poupar ciclos da V-Blank.

```65816
        ; Configura Canal 7 de HDMA -> BG1HOFS ($210D) no NMIHandler
        sep #$20
        .a8
        stz HDMAEN
        lda #$02                ; Modo 2: Write-twice no mesmo registrador
        sta DMAP7
        lda #<BG1HOFS           ; $0D (byte baixo de $210D)
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B               ; Banco $00 (WRAM)
```

Implementamos a sub-rotina `UpdateFloorHDMA` no Game Loop para preencher uma tabela na WRAM com 8 faixas de 8 scanlines no chão, usando apenas deslocamentos de bits (`lsr`/`asl`) e somas para escalar `Camera_X` de `1.125x` até `2.000x`, enquanto o `NMIHandler` apenas aponta o Canal 7 para `HDMA_Floor_Table`.

Regra de ouro: sempre calcule tabelas dinâmicas de HDMA durante o Game Loop na WRAM e deixe o `NMIHandler` apenas configurar os ponteiros e ativar `HDMAEN`, além de alinhar as faixas em múltiplos de 8 scanlines para não cortar tiles 8x8 ao meio.

