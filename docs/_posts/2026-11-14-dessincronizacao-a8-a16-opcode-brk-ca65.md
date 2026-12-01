---
layout: post
title: "Dessincronização entre Diretivas do ca65 e CPU Gerando BRK #$00"
date: 2026-11-14
categories: snes 65816
---

Ao compilar e depurar a rotina de movimento `@WalkRight` no Mesen, a instrução `sta a:MeleeCrabStruct::X_Pos, y` logo após `adc #WALK_SPEED` desapareceu no disassembly e foi substituída por um `BRK #$00` seguido de operandos desalinhados (`ADC #$9901`).

Isso ocorre porque as diretivas `.a8` e `.a16` do `ca65` apenas informam ao assembler quantos bytes emitir para operandos imediatos, sem alterar o estado real da CPU. Como o assembler estava em `.a16`, ele emitiu `adc #WALK_SPEED` com 2 bytes de imediato (`69 01 00`). Porém, a CPU chegou na label `@WalkRight` em modo de 8 bits (`sep #$20`) vindo de um salto anterior, leu apenas `01` como operando do `ADC` e interpretou o byte alto `00` como o opcode da próxima instrução (`$00` = `BRK`).

```65816
@WalkRight:
        rep #$20                ; Sincroniza a CPU real para 16 bits
        .a16                    ; Sincroniza o assembler ca65 para 16 bits
        lda a:MeleeCrabStruct::X_Pos, y
        clc
        adc #WALK_SPEED
        sta a:MeleeCrabStruct::X_Pos, y
```

Corrigimos o problema colocando explicitamente `rep #$20` junto com `.a16` logo na abertura da label `@WalkRight`, garantindo que tanto o assembler quanto o processador estejam no mesmo modo de largura antes de qualquer instrução imediata.

Regra de ouro extraída: toda label que recebe saltos condicionais ou incondicionais deve declarar explicitamente `rep #$20` + `.a16` (ou `sep #$20` + `.a8`) na entrada para nunca depender do estado residual do caminho de origem.
