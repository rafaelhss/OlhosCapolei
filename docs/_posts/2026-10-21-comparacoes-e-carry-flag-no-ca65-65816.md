---
layout: post
title: "Uso da Carry Flag e Aliases de Comparação no ca65 (65816)"
date: 2026-10-21
categories: snes 65816
---

Ao estruturar lógicas de comparação sem sinal (*unsigned*) no Super Nintendo usando o montador **ca65**, era necessário compreender o comportamento exato da **C flag (Carry Flag)** após instruções como `CMP`, `CPX` e `CPY` para evitar desvios condicionais invertidos na verificação de estados (como vida ou posição de entidades).

Diferente de arquiteturas como x86, o processador **W65816** do SNES opera a Carry Flag de forma invertida nas subtrações e comparações, fazendo com que ela atue como uma flag de "Não-Empréstimo" (*No-Borrow*). Quando o registrador é menor que o valor comparado, ocorre um empréstimo e `C = 0`; quando o registrador é maior ou igual ao valor, não há empréstimo e `C = 1`. Além disso, a instrução `CMP` não depende do estado anterior do Carry, dispensando o uso prévio de `CLC` ou `SEC`, mas exige atenção ao tamanho atual dos registradores (8 ou 16 bits via `SEP`/`REP` ou `.a8`/`.a16`).

```65816
.setcpu "65816"

LDA vida_jogador
CMP #10
BLT @vida_baixa         ; Traduzido pelo ca65 para BCC (C = 0: A < 10)
BGE @vida_normal        ; Traduzido pelo ca65 para BCS (C = 1: A >= 10)

LDX posicao_x_inimigo
CPX posicao_x_jogador
BLT @inimigo_a_esquerda ; Desvia se X_Inimigo < X_Jogador (C = 0)
```

Para tornar o código mais legível e evitar confusões com `BCC` e `BCS`, adotamos os apelidos (*aliases*) nativos do **ca65** para o modo `65816`: **`BLT`** (*Branch if Less Than*, equivalente a `BCC` quando `C = 0`) e **`BGE`** (*Branch if Greater or Equal*, equivalente a `BCS` quando `C = 1`), combinados com `BEQ` e `BNE` conforme a **Z flag**.

Regra de ouro: em comparações sem sinal no 65816, `C = 0` (`BLT`/`BCC`) indica "menor que" e `C = 1` (`BGE`/`BCS`) indica "maior ou igual", sem necessidade de limpar ou setar o Carry antes do `CMP`.