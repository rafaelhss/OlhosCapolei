---
layout: post
title: "Entidades Estáticas vs. Pool Dinâmico e Limite de Scanline no SNES"
date: 2026-10-30
categories: snes 65816
---

Ao tentar implementar um Pool dinâmico na RAM para gerenciar múltiplas armas no chão através de loops indexados e cálculos de deslocamento de structs, o pipeline gráfico da `OAMMIRROR` sofreu desalinhamento e corrupção do registrador `X`, gerando sprites de lixo estáticos no pé do herói. Além disso, havia a dúvida sobre a viabilidade de hardware para suportar o herói, 4 inimigos (64x32), 4 armas (16x16) e projéteis simultaneamente.

A instabilidade nos loops ocorreu pelo desalinhamento entre o tamanho real calculado pelo montador `ca65` para as structs e os incrementos manuais nos registradores de índice de 16 bits. Já na contabilidade da PPU, embora 48 slots ocupados fiquem bem abaixo do teto de 128 sprites da OAM, alinhar todas essas entidades na mesma linha horizontal ultrapassa o limite rígido de 34 blocos de 8x8 (17 blocos de 16x16) por scanline, causando flickering ou desaparecimento de sprites.

```65816
; Renderização sequencial estática sem laços dinâmicos
lda WeaponA + WeaponStruct::Active
beq @DesenharWeaponB
lda WeaponA + WeaponStruct::X_Pos
sta OAMMIRROR, x
inx
```

Optamos por abandonar o Pool dinâmico em favor da arquitetura clássica de **entidades estáticas explícitas na RAM** (`WeaponA`, `WeaponB`, etc.) combinada a uma regra de design de jogo que limita a **apenas 1 arma de tiro ativa por vez na tela**. Isso reduziu o pior cenário horizontal de 26 para 20 blocos de 16x16 e manteve o pipeline da OAM 100% previsível.

**Regra de ouro:** Em Assembly 65816, entidades estáticas explícitas eliminam bugs de ponteiros e economizam ciclos preciosos de CPU, enquanto limitar projéteis simultâneos protege o orçamento de largura da scanline da PPU.