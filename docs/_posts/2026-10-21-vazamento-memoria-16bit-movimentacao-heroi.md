---
layout: post
title: "Corrigindo Vazamento de Memória em Escritas de 16-bit na WRAM"
date: 2026-10-21
categories: snes 65816
---

Ao pressionar o direcional para a direita no controle, o herói caminhava na horizontal, mas também deslizava para baixo simultaneamente sem que o botão para baixo estivesse pressionado.

A causa raiz estava no descompasso entre a estrutura de dados na RAM e o modo do acumulador da CPU. No arquivo `GameConstants.inc`, `X_Pos` e `Y_Pos` foram definidos como variáveis de 1 byte (`.byte`), ocupando endereços vizinhos na memória. Porém, a rotina `MoveHero` mantinha o acumulador aberto em 16-bit (`.a16`) durante a atualização das coordenadas, fazendo com que `sta Hero + HeroStruct::X_Pos` gravasse 2 bytes e sobrescrevesse o `Y_Pos` adjacente, além de haver uma troca entre `VER_SPEED` e `HOR_SPEED` nos desvios de movimento.

```65816
CheckRight:
        rep #$20                    ; Abre 16-bit apenas para ler o joypad
        .a16
        lda JOYHELD1
        and #RIGHT_BUTTON
        beq CheckLeft
        sep #$20                    ; Fecha para 8-bit antes de mexer na RAM
        .a8
        lda Hero + HeroStruct::X_Pos
        clc
        adc HOR_SPEED
        sta Hero + HeroStruct::X_Pos ; Grava apenas 1 byte, protegendo Y_Pos
```

Isolamos a leitura de 16-bit (`rep #$20`) estritamente para o teste das máscaras dos botões em `JOYHELD1`. Imediatamente antes de qualquer cálculo ou gravação nas coordenadas `X_Pos` e `Y_Pos`, fechamos o acumulador de volta para 8-bit (`sep #$20` e `.a8`) e corrigimos o uso das variáveis `HOR_SPEED` e `VER_SPEED` nos respectivos eixos.

Sempre feche o acumulador para 8-bit (`sep #$20`) antes de ler ou gravar variáveis declaradas como `.byte` na WRAM para impedir que operações de 16-bit corrompam os bytes vizinhos.