---
layout: post
title: "Consistência entre Modo 8-bit (.a8) e 16-bit (.a16) ao Expandir Structs na WRAM"
date: 2026-11-13
categories: snes 65816
---

Após expandir campos de posição e colisão de 1 byte (`.byte`) para 2 bytes (`.word`) nas structs de entidades na WRAM (como `BigHeroStruct` e `BulletStruct`), o jogo passou a apresentar comportamento instável e corrupção de coordenadas independentemente do alinhamento do código.

No 65816, diretivas como `.a8` e `.a16` apenas orientam o assembler `ca65` na geração dos bytes das instruções, mas quem controla o tamanho real do acumulador em tempo de execução são os flags de status do processador (`sep #$20` e `rep #$20`). Quando um campo da struct passa a ocupar 2 bytes (`.word`), mas rotinas de desenho ou colisão continuam lendo ou gravando esse endereço com o acumulador em 8 bits (ou aplicando máscaras como `and #$00FF`), o byte alto da coordenada é descartado ou o byte vizinho na WRAM é sobrescrito.

```65816
; Toda alteração de tamanho do acumulador deve ser explícita e restaurada:
        rep #$20                ; Coloca Acumulador (A) em 16 bits reais na CPU
        .a16
        lda BigHero + BigHeroStruct::X_Pos
        clc
        adc #16
        sta BigHero + BigHeroStruct::Hurtbox_X2
        sep #$20                ; Restaura Acumulador (A) para 8 bits antes de sair
        .a8
```

Para resolver esse tipo de falha, todas as sub-rotinas devem seguir um contrato rígido de entrada e saída (entrando e saindo em `.a8` e `.i16`) e cada acesso a campos `.word` nas structs precisa ser auditado para garantir que ocorra sob `rep #\$20` sem truncamento de 8 bits.