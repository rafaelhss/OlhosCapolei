---
layout: post
title: "Passagem de Ponteiros pela Pilha e Limpeza com PLY no 65816"
date: 2026-11-14
categories: snes 65816
---

Para reutilizar rotinas genéricas como `MoveMeleeCrab`, `TriggerHeroDamageEffect` e `DrawMeleeCrabHP` entre diferentes instâncias de inimigos, foi necessário passar o endereço base da struct de cada inimigo como argumento.

Na arquitetura 65816, a instrução `pea .loword(VaderCrab)` empilha os 16 bits do endereço da estrutura antes do `jsr`. Como o `jsr` empilha 2 bytes do endereço de retorno no topo da pilha (`1,s` e `2,s`), o ponteiro passado como argumento fica acessível dentro da sub-rotina no deslocamento `3,s` via endereçamento *Stack Relative*. Após o retorno, a pilha precisa ser limpa com `ply` (com índices em 16 bits, `.i16`) para evitar vazamento de stack.

```65816
        ; Chamada no loop principal (.i16 ativo)
        pea .loword(VaderCrab)
        jsr MoveMeleeCrab
        ply                     ; Desempilha os 2 bytes do argumento

        ; Recuperação dentro da sub-rotina
        rep #$20
        .a16
        lda 3,s                 ; Lê o ponteiro acima do endereço de retorno
        tay
```

Consolidamos esse padrão nas rotinas de movimento, dano e desenho de HP, recuperando o ponteiro em `Y` via `lda 3,s` + `tay` e preservando `Y` com `phy`/`ply` sempre que a sub-rotina precisava usar `Y` como índice de tabelas internas.