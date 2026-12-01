---
layout: post
title: "Sobrescrita de Variáveis Vizinha por Largura do Acumulador no 65816"
date: 2026-11-14
categories: snes 65816
---

Durante o desenvolvimento da movimentação dos inimigos (`MeleeCrabStruct`), a gravação do campo `Facing` em `@WalkRight` corrompia o comportamento da IA nos frames seguintes, alterando o fluxo de movimentação. O mesmo ocorria ao gravar sprites na `OAMMIRROR` durante `DrawDroppedWeapon`, onde o sprite da arma sumia ou era jogado para o topo da tela.

No processador 65816, instruções como `LDA`, `STA`, `ADC`, `SBC` e `CMP` não respeitam o tamanho declarado na `.struct` do assembler (`ca65`), mas sim o modo atual da flag `M` do registrador de status (8 ou 16 bits). Quando o acumulador está em 16 bits (`rep #$20`), um `STA` grava 2 bytes consecutivos na memória em formato *little-endian*: o primeiro byte no endereço alvo e o segundo byte no endereço imediatamente seguinte, invadindo o campo vizinho (`State`, no caso da struct, ou a coordenada `Y`, no caso da OAM).

```65816
        ; Exemplo: gravar campo .byte com acumulador em 8 bits
        sep #$20
        .a8
        lda #1
        sta a:MeleeCrabStruct::Facing, y
        rep #$20
        .a16
```

A solução aplicada foi alinhar rigorosamente o modo do acumulador ao tamanho de cada campo antes de ler ou gravar: agrupar operações em `.word` / `.res 2` sob `rep #$20` (`.a16`) e alternar explicitamente para `sep #$20` (`.a8`) antes de manipular variáveis `.byte` ou gravar bytes individuais na `OAMMIRROR`.

Regra de ouro extraída: no 65816, somente execute `STA` em variáveis de 2 bytes (`word` ou `res 2`) quando o acumulador estiver em 16 bits, e alterne para 8 bits sempre que for gravar em campos de 1 byte.