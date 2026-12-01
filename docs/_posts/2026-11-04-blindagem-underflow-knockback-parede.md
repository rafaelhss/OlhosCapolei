---
layout: post
title: "Prevenção de Underflow de 8-bit no Knockback em Bordas de Tela"
date: 2026-11-04
categories: snes 65816
---

Durante o combate corpo a corpo ou com projéteis, ao encurralar o inimigo (`VaderCrab`) na parede esquerda da tela e aplicar múltiplos golpes seguidos, o personagem sofria um teletransporte instantâneo para o lado direito do cenário.

Na aritmética de 8 bits sem sinal, quando a posição `X_Pos` do inimigo está próxima de zero (ex: `2`) e subtraímos o valor fixo de recuo (`sbc #VADER_KNOCKBACK`), ocorre um underflow matemático (`2 - 12 = -10`), fazendo o byte capotar para o topo da faixa (`246` / `$F6`). Como `246` é maior que `SCREEN_LEFT`, a verificação de borda padrão (`cmp #SCREEN_LEFT` / `bcs`) interpretava o valor como uma posição válida à direita e ignorava a trava de limite.

```65816
        lda VaderCrab + VaderCrabStruct::X_Pos
        sec
        sbc #VADER_MELEE_KNOCKBACK
        sta VaderCrab + VaderCrabStruct::X_Pos

        ; Blindagem contra underflow (capotamento para valores altos)
        cmp #240
        bcc @CheckMeleeLeft             ; Se < 240, posição normal
        lda #SCREEN_LEFT                ; Se >= 240, houve underflow; fixa na borda
        sta VaderCrab + VaderCrabStruct::X_Pos
        bra MeleeExit
```

Adicionamos uma faixa de interceptação logo após a subtração do knockback verificando se o resultado atingiu valores iguais ou superiores a `240` (`cmp #240`). Caso o carry seja ativado (`bcs`), o código detecta o estouro negativo, cancela o teletransporte e fixa a coordenada do inimigo exatamente em `#SCREEN_LEFT`.