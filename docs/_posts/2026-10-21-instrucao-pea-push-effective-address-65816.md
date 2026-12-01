---
layout: post
title: "Como funciona a instrução PEA (Push Effective Address) no 65816"
date: 2026-10-21
categories: snes 65816
---

Durante o estudo da arquitetura do Super Nintendo, surgiu a dúvida sobre o papel da instrução `PEA` na programação em Assembly para o processador W65C816, especialmente em rotinas que precisam manipular a pilha ou configurar registradores sem sujar os registradores principais.

Apesar de a sigla significar *Push Effective Address*, na prática a instrução empilha diretamente um valor constante imediato de 16 bits na Stack, decrementando o Stack Pointer (`S`) em 2 bytes. Uma característica fundamental dela é ignorar completamente as flags de tamanho do acumulador (`m`) e dos índices (`x`), empilhando sempre 16 bits cheios sem alterar o valor do Acumulador (`A`) nem afetar flags do processador.

```65816
; Empilha o valor de 16 bits diretamente sem alterar A
PEA $1234

; Uso prático para alterar o Data Bank Register (B) via pilha
PEA $7E7E
PLB
PLB
```

No fluxo do projeto, esse mecanismo se mostrou essencial tanto para passar endereços de memória como parâmetros para sub-rotinas (como `PEA OAMMIRROR` antes de `UpdateOAMRAM`) quanto para inicializar o Data Bank Register (`B`) no boot através de `PEA` seguido de `PLB`.

A regra de ouro extraída é usar `PEA` sempre que for necessário colocar constantes ou endereços de 16 bits na pilha de forma rápida e preservando o estado atual do Acumulador.