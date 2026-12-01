---
layout: post
title: "Implementando Facing e Espelhamento por Hardware na OAM do BigHero"
date: 2026-10-29
categories: snes 65816
---

Ao começar a lógica de arremesso de objetos, percebemos que o personagem principal (`BigHero`) não possuía controle de direção (`Facing`), diferente dos inimigos. Sem saber para qual lado o herói estava olhando, qualquer projétil lançado sairia sempre na mesma direção e o sprite não acompanharia o movimento horizontal.

Na arquitetura gráfica do Super Nintendo (PPU), cada entrada na tabela OAM possui um byte de atributos onde o bit 6 (`$40`) controla o espelhamento horizontal (Horizontal Flip) diretamente por hardware. Além de ativar esse bit com um `eor #$40`, uma matriz composta por múltiplos blocos de 16x16 pixels precisa ter os deslocamentos horizontais internos invertidos (`16 - Offset_Original`) para que o personagem não se desmonte visualmente ao virar para a esquerda.

```65816
        lda BigHero + BigHeroStruct::Facing
        beq @NoXFlip
        lda #16
        sec
        sbc (DP_HERO_LAYOUT_PTR),y
        bra @ApplyXPos
@NoXFlip:
        lda (DP_HERO_LAYOUT_PTR),y
```

Adicionamos o campo `Facing` na estrutura `BigHeroStruct` (`$00` para direita, `$01` para esquerda), atualizando-o dentro da rotina de movimentação `MoveBigHero` conforme os direcionais pressionados. No loop de renderização `DrawBigHero`, interceptamos o deslocamento X e o byte de atributos da matriz na ROM para aplicar a inversão de coluna e a máscara `$40` dinamicamente.

Espelhar sprites compostos via manipulação de atributos OAM economiza espaço precioso na VRAM, pois elimina a necessidade de duplicar tiles gráficos virados para a esquerda.