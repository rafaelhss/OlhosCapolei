---
layout: post
title: "Arquitetura orientada a dados: usando tokens sentinelas na matriz de sprites para elementos dinâmicos"
date: 2026-11-30
categories: snes 65816
---

Para exibir asas animadas nos ombros dos inimigos apenas quando estivessem no modo aéreo (`MOVE_MODE_AIR`) e acima do limite da rua (`Y < STREET_TOP_Y`), a primeira abordagem injetava sprites diretamente na `OAMMIRROR` fora da tabela de layout do personagem. Isso criava sprites ocultos no código que dificultavam a manutenção futura e duplicavam a lógica de espelhamento (`Facing`) e *culling* de tela.

Como cada matriz de metasprite 4x4 já possuía slots ignorados marcados com `$FF` (`EMPTY_TILE`), consolidamos a renderização na própria tabela de dados introduzindo um segundo token sentinela explícito: `WING_SLOT = $FE`.

```65816
; Na matriz de layout: posicionamento e H-Flip explícitos nos ombros
.byte 0, 16,WING_SLOT, $71, 16, 16,$22,$31, 32, 16,$24,$31, 48, 16,WING_SLOT, $31

; No loop de renderização: substitui $FE pelo tile animado via FrameCounter
        lda FrameCounter
        and #%00001000
        beq @WingFrame0
        lda #WING_TILE_DOWN
```

Dessa forma, `RenderMeleeCrabSprites` trata `\(FF` como vazio e intercepta `\)FE`: se o inimigo não estiver voando acima do meio-fio, o slot é ignorado sem custo de OAM; caso contrário, o token é substituído dinamicamente por `WING_TILE_UP` ou `WING_TILE_DOWN` (alternados a cada 8 frames pelo bit 3 de `FrameCounter`) e segue o fluxo normal de posicionamento e inversão horizontal da matriz.

Manter todos os componentes visuais declarados na matriz de layout garante uma única fonte da verdade e permite ajustar offsets e espelhamento por frame de animação sem adicionar desvios condicionais no código.