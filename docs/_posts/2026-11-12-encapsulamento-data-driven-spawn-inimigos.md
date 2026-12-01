---
layout: post
title: "Encapsulamento Data-Driven e Reutilização de Spawn de Inimigos"
date: 2026-11-12
categories: snes 65816
---

A inicialização de múltiplos inimigos (`VaderCrab`, `DengueCrab` e `RapaNuiCrab`) em `InitDemo` exigia blocos repetitivos de código para preencher atributos idênticos da `MeleeCrabStruct`, como `HP`, `Tile_Count` e timers de animação. Isso dificultava a manutenção e impedia o reaproveitamento dessa lógica de reset durante o gameplay.

Na arquitetura 65816, estruturas na WRAM podem ser manipuladas de forma genérica usando ponteiros de 16 bits nos registradores de índice (`X` ou `Y`), enquanto tabelas na ROM delimitam o conjunto de dados através da subtração entre rótulos de início e fim (`Table_End - Table_Start`) resolvida em tempo de compilação pelo `ca65`.

```65816
Table_Init_MeleeCrabs:
    .word .loword(VaderCrab)
    .byte $20, (SCREEN_BOTTOM), ENEMY_TYPE_VADER, $00
Table_Init_MeleeCrabs_End:

; Loop de leitura usando cálculo automático de tamanho da tabela:
    cpy #(Table_Init_MeleeCrabs_End - Table_Init_MeleeCrabs)
    bcc @Loop
```

Separamos a configuração em uma tabela de boot (`Table_Init_MeleeCrabs`) lida por `InitAllMeleeCrabs` e extraímos os valores padrão compartilhados para a sub-rotina exportada `SetupDefaultMeleeStats`, que recebe o ponteiro da struct em `X`.

Com `SetupDefaultMeleeStats` exportada, qualquer sistema de ondas ou respawn pode resetar um inimigo configurando apenas suas coordenadas únicas e apontando `X` para sua struct.