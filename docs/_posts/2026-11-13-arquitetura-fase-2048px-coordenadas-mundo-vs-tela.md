---
layout: post
title: "Expansão da Fase para 2048 Pixels: Coordenadas de Mundo (16-bit) vs. Tela"
date: 2026-11-13
categories: snes 65816
---

Para permitir que o herói avance e recue por uma fase de 2048 pixels (`$0000` a `$07FF`) sem que inimigos deixados para trás desapareçam ou "deem a volta" na tela, as posições horizontais precisaram migrar de 8 bits (`.byte`) para 16 bits (`.word`), enquanto a câmera passou a operar de forma bidirecional sem deslocar as coordenadas das entidades.

No 65816, alternar o acumulador para 16 bits (`rep #$20`) faz toda instrução `LDA`/`STA` ler ou gravar 2 bytes consecutivos. Usar variáveis temporárias de 1 byte na Direct Page para valores de 16 bits (ou sobrepor endereços vizinhos como `DP_HERO_CENTER_X` e `DP_HERO_CENTER_Y`) corrompe os bytes adjacentes e causa comportamentos erráticos na física e na IA. Além disso, o hardware da OAM usa coordenadas de 8 bits (`0..255`), exigindo recorte (*culling*) antes de gravar sprites fora da visão da câmera.

```65816
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc Camera_X            ; Screen_X = World_X - Camera_X
        sta z:DP_TEMP_07        ; Salva em temporária garantida de 2 bytes ($32-$33)
        clc
        adc #64                 ; Desloca janela [-64..255] para [0..319]
        cmp #(256 + 64)         ; Se >= 320, entidade está totalmente fora da tela
        sep #$20
        .a8
        bcs @AbortaDesenho
```

Convertemos `X_Pos`, `Hurtbox_X1/X2`, `Hitbox_X1/X2` e `Target_Attack_X` para `.word` nas structs e tabelas de boot, atualizamos a câmera em `BigHero.s` para avançar quando `Screen_X > 140` e recuar quando `Screen_X < 80` (entre `0` e `1792`), e aplicamos o cálculo `Screen_X = World_X - Camera_X` com *culling* nas rotinas de renderização, escondendo tiles individuais fora de `0..255` em `Y = \$F0`.

Regra de ouro: sempre reserve pares alinhados de 2 bytes na Direct Page (como `DP_TEMP_07` em `\$32`) para valores de 16 bits e nunca misture variáveis temporárias de 8 bits e 16 bits no mesmo endereço base.