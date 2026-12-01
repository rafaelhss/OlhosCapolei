---
layout: post
title: "Cálculo de Tamanho de Transferência DMA para Tiles 4BPP na VRAM"
date: 2026-10-16
categories: snes 65816
---

Após adicionar novos inimigos no `Init.s` referenciando os índices de tiles `$15`, `$16`, `$17` e `$18`, os gráficos desses sprites não apareciam na tela, mesmo estando devidamente configurados na OAM.

No modo gráfico 4BPP utilizado para os sprites do SNES, cada tile de 8x8 pixels ocupa exatamente 32 bytes na VRAM. A rotina de carregamento estava configurada para transferir `$0200` (512 bytes) via pilha para o DMA. Dividindo 512 bytes por 32 bytes por tile, apenas os primeiros 16 tiles (índices `$00` a `$0F`) estavam sendo enviados para a memória de vídeo. Os índices a partir de `$15` (21º tile em decimal, que exige pelo menos 704 bytes transferidos) apontavam para uma área vazia da VRAM.

```65816
        rep #$20                        ; Coloca o Acumulador A em 16-bit
        lda #$0400                      ; Aumentado de $0200 para $0400 (1024 bytes = 32 tiles)
        pha                             ; Empilha o tamanho da transferência para o DMA
        sep #$20                        ; Retorna o Acumulador A para 8-bit
```

A solução foi expandir o valor empilhado na rotina de transferência de `#\$0200` (512 bytes) para `#\$0400` (1024 bytes), permitindo o carregamento simultâneo de até 32 tiles de 8x8 pixels e cobrindo toda a faixa até o tile `\$18`.

**Regra de ouro:** Cada tile 4BPP custa 32 bytes; sempre multiplique o índice máximo desejado (mais um) por 32 para definir o tamanho mínimo da transferência DMA para a VRAM.