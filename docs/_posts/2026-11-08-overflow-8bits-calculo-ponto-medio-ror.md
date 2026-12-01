---
layout: post
title: "Evitando Overflow de 8 Bits no Cálculo de Ponto Médio com ROR"
date: 2026-11-08
categories: snes 65816
---

Ao calcular o ponto médio vertical (`Y`) entre o topo e a base da hurtbox do personagem para centralizar um efeito visual de explosão, a coordenada final resultava sempre em zero ou posicionava o sprite no topo da tela.

Como a resolução vertical do SNES chega a 224 pixels, somar `Hurtbox_Y1` e `Hurtbox_Y2` na parte inferior da tela ultrapassa o limite máximo de 255 de um registrador de 8 bits (`.a8`), gerando um overflow cujo bit excedente vai para a flag de Carry (`C`). Ao dividir o resultado por 2 usando `lsr a`, a instrução descarta o Carry e injeta um zero no bit mais significativo, corrompendo o cálculo.

```65816
        lda BigHero + BigHeroStruct::Hurtbox_Y1
        clc
        adc BigHero + BigHeroStruct::Hurtbox_Y2 ; Se passar de 255, ativa o Carry
        ror a                                   ; Divide por 2 puxando o Carry de volta
        sta Pow + PowStruct::Y_Pos
```

Substituímos `lsr a` por `ror a` (Rotate Right), instrução que realiza a divisão por 2 trazendo o bit da flag de Carry de volta para o bit 7 do Acumulador, preservando a precisão matemática em 8 bits sem precisar alternar o processador para modo 16 bits.