---
layout: post
title: "Espelhamento Dinâmico com Largura Variável e Matrizes de Layout na OAM"
date: 2026-10-28
categories: snes 65816
---

Ao adicionar dois blocos extras de 16x16 na garra de ataque do `VaderCrab` (aumentando o frame de 16 para 18 blocos), o espelhamento horizontal (`Facing == 0`) desalinhava os sprites e lia lixo da memória. Além disso, o `BigHero` precisava ser refatorado de código hardcoded para uma arquitetura escalável de animações.

A fórmula de inversão horizontal usava uma largura fixa de 48 pixels (`64 - 16`) e lia os offsets de uma tabela estática de 64 bytes, estourando os limites quando o ataque esticava o personagem para 80 pixels de largura (72 bytes de tabela).

```65816
lda #48                 ; Eixo de inversão padrão (4 colunas = 64px)
ldx VaderCrab + VaderCrabStruct::State
cpx #STATE_ATACKING
bne @ApplyInversion
ldx VaderCrab + VaderCrabStruct::Attacking_Anim_Frame
beq @ApplyInversion
lda #64                 ; Eixo expandido para 5 colunas (80px) no frame de ataque
```

Refatoramos ambos os personagens para usar ponteiros de layout na Direct Page (`DP_LAYOUT_PTR` e `DP_HERO_LAYOUT_PTR`), permitindo trocar frames inteiros apenas apontando `.loword(Tabela)`. No `VaderCrab`, ajustamos dinamicamente o eixo de subtração para `#64` e o limite do loop para `cpy #72` exclusivamente durante o frame estendido, substituindo pipes (`|`) por vírgulas (`,`) na sintaxe do `ca65`.