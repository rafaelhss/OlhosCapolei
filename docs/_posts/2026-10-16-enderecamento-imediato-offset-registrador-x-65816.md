---
layout: post
title: "Endereçamento Imediato vs Absoluto e Ponteiro Dinâmico com X no 65816"
date: 2026-10-16
categories: snes 65816
---

Ao analisar as rotinas de inicialização da OAM em `Init.s`, surgiram duas dúvidas de arquitetura 65816: por que o registrador `X` não era zerado antes do `OAMLoop` de limpeza e por que a instrução `ldx #$0200` usava o símbolo `#` (valor literal) em vez de acessar diretamente o endereço `$0200`.

No 65816, instruções sem `#` (como `ldx $0200`) buscam o conteúdo armazenado dentro daquele endereço de memória, enquanto o prefixo `#` carrega o número puro no registrador. O offset real só é calculado na instrução indexada seguinte (`sta OAMMIRROR, X`), que soma o endereço base `OAMMIRROR` ao valor numérico guardado em `X`. Além disso, como cada sprite ocupa 4 bytes consecutivos na tabela principal, o registrador `X` atua como um ponteiro dinâmico ao longo do código.

```65816
        sep #$20                            ; Coloca o acumulador A em 8-bit para gravar 1 byte exato
        ldx #(OAMMIRROR_SIZE - $20)         ; Carrega o deslocamento literal $0200 (512) em X
        lda #$00                            ; Valor 0 em 8-bit
        sta OAMMIRROR, X                    ; Grava exatamente no endereço OAMMIRROR + $0200
```

Consolidamos o entendimento de que `X` preserva sua contagem após a configuração dos sprites ativos, permitindo que o `OAMLoop` limpe automaticamente apenas os slots restantes até `cpx #(OAMMIRROR_SIZE - $20)`. Também confirmamos que o uso de expressões com constantes como `#(OAMMIRROR_SIZE - $20)` substitui números mágicos mantendo exatamente o mesmo resultado após a compilação no `ca65`.