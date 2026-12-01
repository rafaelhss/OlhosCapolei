---
layout: post
title: "Separando Lógica e Renderização: Structs na WRAM e OAM Mapper"
date: 2026-10-21
categories: snes 65816
---

Ao tentar movimentar um inimigo composto por 12 tiles diferentes na tela, manipular diretamente os endereços da tabela `OAMMIRROR` durante a lógica de movimento mostrou-se inviável e propenso a desalinhamentos. Além disso, o loop antigo do jogador iterava 8 vezes (`cpx #$0008`), invadindo e empurrando acidentalmente os sprites vizinhos na memória.

No 65816, uma `.struct` do montador `ca65` não cria um objeto real em tempo de execução, mas funciona como uma tabela de offsets numéricos que facilita o cálculo de endereços na WRAM. Separar a posição lógica central da entidade da montagem visual dos blocos permite que a inteligência artificial altere apenas um par de coordenadas enquanto uma rotina dedicada traduz esses dados para a OAM.

```65816
.struct EnemyStruct
    X_Pos       .byte
    Y_Pos       .byte
    Tile_Count  .byte
.endstruct

; Tabela estática de offsets relativos (Offset_X, Offset_Y, Tile, Atributos)
InimigoGrande_Layout:
    .byte 0,   0,  $06, $00
    .byte 248, 16, $08, $00    ; -8 em complemento de dois para deslocar à esquerda
```

Refatoramos o Herói e o Inimigo Grande para guardarem suas coordenadas na RAM e criamos rotinas de desenho (`DrawHero` e `DrawEnemy1`) que leem a posição base, somam os offsets de uma tabela estática e escrevem sequencialmente na `OAMMIRROR` a partir de índices distintos no registrador `X` (`#0` para o Herói e `#32` para o Inimigo), respeitando o limite exato de bytes de cada layout (`#32` e `#48`).

Sempre isole a lógica de movimentação da escrita na OAM e nunca deixe duas entidades compartilharem o mesmo índice inicial no registrador `X` durante a renderização.