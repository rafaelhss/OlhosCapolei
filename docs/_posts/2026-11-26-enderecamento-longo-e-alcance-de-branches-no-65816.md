---
layout: post
title: "Modos de Endereçamento Longo (f:) e Alcance de Branches no 65816"
date: 2026-11-26
categories: snes 65816
---

Durante a refatoração do sistema de spawn de armas entre `Init.s` e `Stage.s`, o montador `ca65` acusou dois erros distintos de compilação: `Error: Illegal addressing mode` ao tentar indexar uma tabela de 24 bits (`f:`) usando o registrador `Y`, e `Error: Range error` nos desvios condicionais (`beq` e `bcs`) da rotina `UpdateStageDirector` após ela crescer para tratar inimigos e armas.

Na arquitetura 65816, o endereçamento longo de 24 bits (`f:Endereco, x`) aceita indexação exclusivamente pelo registrador `X`, não existindo modo indexado por `Y` para endereços de 24 bits. Já as instruções de desvio condicional relativo (`beq`, `bne`, `bcs`, `bcc`) possuem alcance limitado a um byte com sinal (-128 a +127 bytes de deslocamento), falhando quando o rótulo de destino fica distante.

```65816
        ; Inversão de branch para superar o limite de -128..+127 bytes
        lda a:0, y
        cmp #$FFFF
        bne @CheckCam
        jmp @Done16
```

Para os branches longos no `Stage.s`, invertemos a condição lógica com um desvio curto seguido de um salto absoluto (`jmp @Done16`). Para o acesso às structs e tabelas sem depender de operações confusas na pilha, ajustamos os papéis dos registradores de índice (`Y` apontando para a struct na WRAM e `X` reservado para indexar tabelas em 24 bits com `f:`).

Regra prática no 65816: reserve `X` sempre que precisar ler tabelas distantes com `f:` e mantenha branches condicionais curtos, delegando saltos maiores para `jmp`.