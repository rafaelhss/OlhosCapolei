---
layout: post
title: "Estabilidade de Registradores e Ponteiro da OAM no SNES (.a8 / .i16)"
date: 2026-11-08
categories: snes 65816
---

Ao adicionar uma nova rotina de renderização de inimigos (`DrawVaderCrab`), a tela corrompeu completamente, espalhando pedaços do herói e das armas por coordenadas aleatórias e fazendo os sprites desaparecerem.

No processador 65816, instruções como `sep #$30` alteram o tamanho tanto do Acumulador quanto dos registradores de índice (`X` e `Y`) para 8 bits (`.i8`). Como o motor gráfico principal (`Main.s`) operava assumindo índices de 16 bits (`.i16`) para indexar a tabela `OAMMIRROR` através do registrador `X`, reduzir o índice para 8 bits truncou a metade superior do ponteiro e destruiu o alinhamento dos incrementos `inx` e `iny`.

```65816
        rep #$20
        .a16
        lda 3,s                 ; Recupera ponteiro da struct na pilha em 16-bit
        tay
        sep #$20                ; Volta APENAS o Acumulador para 8-bit
        .a8
        .i16                    ; Mantém X e Y intactos em 16-bit para a OAM
```

A solução definitiva foi manter o barramento de índices estritamente travado em `.i16` durante todo o ciclo de desenho, utilizando `rep #$20` e `sep #$20` apenas para manipular ponteiros de 16 bits no Acumulador. Para ler tabelas de endereços `.word` da ROM sem alterar o tamanho dos registradores, quebramos a leitura em duas passadas consecutivas de 8 bits usando endereçamento indireto longo.

Regra de ouro: nunca altere o tamanho dos registradores de índice (`rep #$10` / `sep #$10`) no meio do loop de preenchimento da OAM sem antes salvar e restaurar o contexto global esperado pelo motor gráfico.