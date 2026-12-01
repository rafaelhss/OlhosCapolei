---
layout: post
title: "Controle de Fluxo e Branches Condicionais no 65c816 (SNES)"
date: 2026-10-21
categories: snes 65816
---

Durante o estudo de controle de fluxo em Assembly para o Super Nintendo, foi necessário estruturar desvios condicionais e incondicionais baseados no resultado de comparações e operações lógicas. Sem o controle correto das bandeiras (flags) do processador e do alcance dos saltos, o fluxo de execução do código não consegue bifurcar corretamente entre diferentes rotinas.

Na arquitetura da CPU 65c816 do SNES, as instruções de branch avaliam diretamente o estado atual do registrador de status (flags Zero `Z`, Carry `C`, Negativo `N` e Overflow `V`) definido pela instrução imediatamente anterior, como `CMP`, `CPX` ou `CPY`. Além disso, os branches condicionais padrão operam com endereçamento relativo curto, limitando o deslocamento do contador de programa (`PC`) a um intervalo de `-128` a `+127` bytes (com exceção do `BRL`, que permite saltos incondicionais de `-32768` a `+32767` bytes).

```65816
    LDA #$00          ; Carrega o valor 0 no registrador A
    CMP #$00          ; Compara A com 0 (ativa a flag Z)
    BEQ eh_igual      ; Desvia para 'eh_igual' se Z = 1
    
    BRA fim           ; Salto relativo curto incondicional

eh_igual:
    ; Rotina executada quando os valores são iguais

fim:
    RTS
```

Para implementar os desvios corretamente, posicionamos a instrução de branch (`BEQ`, `BNE`, `BCS`, `BCC`, `BMI`, `BPL`, `BVS`, `BVC`) logo após a instrução de comparação (`CMP`) que altera as flags desejadas. Quando o destino do salto ultrapassa o limite de `-128` a `+127` bytes de um branch comum, a solução aplicada consiste em inverter a condição do branch e combiná-lo com uma instrução de salto longo (`JMP` ou `JML`).

**Regra de ouro:** Sempre posicione o branch imediatamente após a instrução que modifica as flags de status e utilize saltos longos (`JMP`/`JML`) com condição invertida sempre que o destino exceder o alcance de 1 byte com sinal (`-128` a `+127` bytes).