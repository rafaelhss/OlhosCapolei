---
layout: post
title: "Forçando Endereçamento Absoluto no ca65 para OAMMIRROR com Índices de 16 bits"
date: 2026-10-24
categories: snes 65816
---

Durante a estruturação do projeto em Assembly 65816 sem o mapeamento nativo dos segmentos ZEROPAGE ou DIRECT no `MemoryMap.cfg`, o salvamento de dados no buffer da OAM utilizando o índice X (`sta OAMMIRROR, X`) exigiu atenção especial para não corromper o endereçamento da memória.

Como o compilador foi configurado para operar com os registradores de índice X e Y travados em 16 bits (`.i16` / `rep #$10`) e o acumulador em 8 bits (`.a8` / `sep #$20`), o montador `ca65` pode tentar otimizar instruções para endereçamento de Direct Page e truncar o índice de 16 bits se o tamanho do endereço não for explicitado.

```65816
; Força o ca65 a gerar o opcode absoluto de 16 bits
; Evita o truncamento do registrador de índice X (.i16)
sta a:OAMMIRROR, X
```

Para resolver o problema de forma definitiva, aplicamos explicitamente o prefixo de endereçamento absoluto `a:` diretamente na instrução de armazenamento (`sta a:OAMMIRROR, X`), obrigando o `ca65` a emitir opcodes absolutos de 16 bits.

Regra de ouro: ao trabalhar com `.i16` e variáveis alocadas no segmento BSS (`$001000`), utilize sempre o prefixo `a:` em instruções indexadas para garantir o cálculo completo do endereço.