---
layout: post
title: "Controle de HP e Máquina de Estados de Morte do Herói no 65816"
date: 2026-11-30
categories: snes 65816
---

No projeto, o personagem principal (`BigHero`) recebia impactos dos inimigos com knockback e `HurtTimer`, mas não havia subtração de pontos de vida (`HP`) nem transição de morte quando a vida chegava a zero.

Para replicar a arquitetura já aplicada nos inimigos (`MeleeCrabStruct`), a estrutura `BigHeroStruct` precisava armazenar o estado atual (`STATE_WALKING`, `STATE_DYING`, `STATE_DEAD`) e os temporizadores da animação de morte (`Dying_Timer`, `Dying_Anim_Timer`, `Dying_Anim_Frame`). Além disso, ao refatorar a rotina de dano, a remoção de um nível de pilha exigia ler o ponteiro do inimigo diretamente do registrador `Y` em vez de `3,s`, e as comparações AABB do eixo X precisavam rodar em 16 bits completos sem máscara `and #$00FF` para não quebrar com o scroll horizontal da fase.

```65816
        lda BigHero + BigHeroStruct::HP
        sec
        sbc #1                          ; Subtração saturada de HP
        bcs @SaveHP
        lda #0                          ; Evita underflow abaixo de 0
@SaveHP:
        sta BigHero + BigHeroStruct::HP
        beq @StartHeroDeath             ; Se HP == 0, transita para STATE_DYING
```

Aplicamos a subtração saturada de HP em `ExecuteHeroHit`, bloqueamos controles e hurtbox em `MoveBigHero` quando `State >= STATE_DYING` e adicionamos o piscar de invencibilidade (flicker) em `DrawBigHero` alternando frames durante o `HurtTimer`.

Regra de ouro: sempre proteja rotinas de dano e movimento verificando o estado do personagem logo no início, evitando golpes repetidos durante a animação de morte.