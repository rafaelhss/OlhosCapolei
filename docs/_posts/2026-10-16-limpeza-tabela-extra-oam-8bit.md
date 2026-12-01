---
layout: post
title: "Limpeza Segura da Tabela Extra da OAM em Modo 8 bits"
date: 2026-10-16
categories: snes 65816
---

Na inicialização da tabela de sprites (`OAMMIRROR`) no `Init.s`, a limpeza da tabela extra (`OBJLoop`) estava sendo feita em modo de 16 bits, gerando risco de desalinhamento e corrupção dos bits de tamanho e sinal dos sprites ativos.

A OAM do SNES possui um tamanho físico fixo de 544 bytes (`$0220`), dividido em 512 bytes (`$0200`) para a tabela principal (4 bytes por sprite) e 32 bytes (`$20`) para a tabela extra, onde cada byte armazena os bits de tamanho e o bit 9 da posição X de 4 sprites simultaneamente. Executar o `OBJLoop` em 8 bits garante a escrita byte a byte até o limite exato de `$0220`, enquanto zerar os primeiros bytes da tabela extra assegura que os sprites ativos (0 a 15) mantenham tamanho padrão e coordenadas válidas.

```65816
sep #$20                ; Volta o Acumulador para 8 bits antes da tabela extra
lda #$00
OBJLoop:
    sta OAMMIRROR, X    ; Limpa byte por byte até o limite de 544 bytes
    inx
    cpx #$0220
    bne OBJLoop

ldx #$0200
stz OAMMIRROR + 3, X    ; Garante bits zerados para os sprites 12 a 15
```

Alteramos o `OBJLoop` no `Init.s` para rodar com o acumulador em 8 bits (`sep #$20`) até `$0220`, e zeramos explicitamente com `stz` os primeiros bytes a partir de `$0200` correspondentes aos sprites ativos.