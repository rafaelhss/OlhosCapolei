---
layout: post
title: "Endereçamento Imediato (#) vs Absoluto e Gravação em 16 Bits"
date: 2026-10-13
categories: snes 65816
---

Ao criar a constante `ACCELERATION = $02` e tentar armazená-la na nova variável de WRAM `CURR_ACCELERATION = $0308`, o Memory Viewer do emulador Mesen continuava exibindo `$00` no endereço `$0308` em vez do valor esperado `$02`.

No assembler `ca65`, escrever `lda ACCELERATION` sem o prefixo `#` instrui o processador a realizar um endereçamento direto/absoluto, lendo o conteúdo armazenado no endereço de memória `$0002` (que estava zerado) em vez de carregar o número literal 2. Além disso, quando o acumulador `A` está em modo de 16 bits (`rep #$20`), o comando `sta $0308` grava obrigatoriamente dois bytes consecutivos na RAM: o byte baixo em `$0308` e o byte alto no vizinho `$0309`.

```65816
ACCELERATION      = $02
CURR_ACCELERATION = $0308

        lda #ACCELERATION       ; '#' carrega o valor literal $02
        and #$00FF              ; limpa o byte alto para segurança em 16 bits
        sta CURR_ACCELERATION   ; grava $02 em $0308 e $00 em $0309
```

Corrigimos o código adicionando o símbolo `#` antes da constante (`lda #ACCELERATION`) para forçar o modo de endereçamento imediato. Também confirmamos que manter o byte alto limpo (via `and #$00FF` ou `sep #$20`) evita corromper variáveis adjacentes na WRAM durante escritas em 16 bits.

Regra de ouro: use `#` sempre que quiser carregar o valor numérico de uma constante, e omita o `#` apenas quando quiser ler ou escrever o conteúdo de um endereço de memória.