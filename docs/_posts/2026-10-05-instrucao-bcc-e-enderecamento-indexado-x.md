---
layout: post
title: "Controle de Fluxo com BCC e Endereçamento Indexado com X no 65816"
date: 2026-10-05
categories: snes 65816
---

Ao analisar uma rotina de transferência de dados gráficos para a VRAM (`VRAMLoop`), surgiu a dúvida sobre como o loop lê sequencialmente os bytes de um arquivo binário (`SpriteData`) e como o processador decide o momento exato de encerrar a repetição.

Na arquitetura 65816, a instrução `lda SpriteData, X` utiliza o endereçamento indexado absoluto: a CPU soma o endereço base do rótulo `SpriteData` ao valor atual do registrador `X` para encontrar o byte exato na memória. Para controlar o limite do loop, a instrução `cpx #$80` compara o valor de `X` com o total de bytes desejado, afetando a flag de Carry. Em seguida, o `bcc` (*Branch if Carry Clear*) executa o desvio de volta ao início do loop enquanto a flag de Carry estiver limpa (`C = 0`), o que ocorre sempre que `X` for menor que `$80` em comparações sem sinal.

```65816
        ldx #\$00                ; Inicializa o índice/contador em zero
VRAMLoop:
        lda SpriteData, X       ; Lê o byte em (SpriteData + X)
        sta VMDATAL             ; Escreve o byte baixo na VRAM
        inx                     ; Incrementa X para o próximo byte
        lda SpriteData, X       ; Lê o byte seguinte em (SpriteData + X)
        sta VMDATAH             ; Escreve o byte alto na VRAM
        inx                     ; Incrementa X novamente
        cpx #\$80                ; Compara X com \$80 (128 bytes)
        bcc VRAMLoop            ; Desvia se C = 0 (enquanto X < \$80)
```

A estrutura consolida o uso de `X` simultaneamente como ponteiro de leitura na ROM e contador de progresso, garantindo que exatamente `$80` bytes (quatro sprites) sejam lidos em pares consecutivos antes de o fluxo seguir adiante.

Regra de ouro: em comparações sem sinal com `cpx`, o `bcc` funciona como um "desvie se for menor que", mantendo o loop ativo até que o contador atinja o limite estipulado.