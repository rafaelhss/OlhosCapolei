---
layout: post
title: "Prevenção de Crashes por Desalinhamento de Flags M/X e Tabelas de Boot no 65816"
date: 2026-11-13
categories: snes 65816
---

Durante a refatoração das structs de 8 para 16 bits, ocorreram travamentos com tela preta, sprites corrompidos na `OAMMIRROR` e descarrilamento do Program Counter (`PC`) após alguns segundos de jogo ou durante ataques direcionais.

No processador 65816, o tamanho dos operandos imediatos e das operações de pilha depende das flags de status `M` (Acumulador 8/16-bit) e `X` (Índices 8/16-bit). Quando um salto condicional (`bne`) pula sobre uma instrução `rep #$20`, o código subsequente executa com o acumulador em 8 bits enquanto o assembler `ca65` emite instruções de 16 bits, desalinhando a leitura de opcodes. Da mesma forma, alterar o tamanho de campos nas structs sem ajustar o passo de leitura nas tabelas de inicialização (`Init.s`) ou sem proteger os registradores no `NMIHandler` faz gravações invadirem áreas críticas da WRAM e da pilha (`SP`).

```65816
; Sempre altere o modo do acumulador ANTES de saltos condicionais
lda a:MeleeCrabStruct::Facing, y
rep #$20                        ; Garante .a16 nos dois caminhos do branch
.a16
bne @HitboxDireitaAtaque

@HitboxEsquerdaAtaque:
lda a:MeleeCrabStruct::X_Pos, y
```

Alinhamos o passo das tabelas de boot no `Init.s` para o novo tamanho em bytes (`7 bytes` por entrada em `Table_Init_Weapons` e `Table_Init_MeleeCrabs`), garantimos que `rep #\$20` ocorresse antes de qualquer desvio condicional nas rotinas de hitbox e blindamos o `NMIHandler` salvando `A`, `X` e `Y` em 16 bits (`rep #\$30` + `pha/phx/phy`) e forçando `rep #\$10` antes de manipular o Stack Pointer com `tsx`/`txs`.

Regra de ouro: nunca coloque `rep #\$20` ou `sep #\$20` apenas em um ramo de um desvio condicional; defina a largura dos registradores antes do branch e mantenha as diretivas `.a8`/`.a16` e `.i8`/`.i16` rigorosamente sincronizadas com o hardware.