---
layout: post
title: "Movimentação de Dados no 65816: Instruções LDA e STA"
date: 2026-10-10
categories: snes 65816
---

Ao iniciar a escrita de rotinas no SNES, surge a necessidade fundamental de ler dados externos, manipulá-los e enviá-los para a memória RAM ou para o controle direto do hardware do console.

Na arquitetura do processador W65C816, o Acumulador (A) atua como o registrador principal de trabalho onde a maior parte das operações acontece. Para alimentar esse registrador e depois gravar os resultados fora dele, o conjunto de instruções oferece `LDA` (Load Accumulator) e `STA` (Store Accumulator), que podem operar tanto em modo de 8 bits quanto de 16 bits dependendo da configuração atual.

```65816
LDA #$1F        ; Carrega o valor imediato $1F no Acumulador (A)
STA $2122       ; Envia o valor de A para o registrador de paleta (CGRAM)
LDA #$0F        ; Carrega o valor de brilho máximo
STA $2100       ; Grava no registrador de hardware para ativar a tela
```

Utilizamos `LDA` com o prefixo `#` para carregar valores imediatos ou sem prefixo para ler endereços de memória, e `STA` para escrever o conteúdo atual do Acumulador na RAM espelhada (como `$7E0010`) ou em registradores de vídeo (como `$2100` e `$2122`).

Regra de ouro: `LDA` traz o dado para o centro de operações (`A`), enquanto `STA` despacha o resultado de `A` para a memória ou para os registradores do console.