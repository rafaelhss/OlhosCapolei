---
layout: post
title: "Rastreamento Dinâmico de Direção (Facing) Durante o Preparo do Ataque"
date: 2026-11-08
categories: snes 65816
---

Durante o combate, se o jogador atravessasse o inimigo enquanto ele já havia parado para atacar, o inimigo continuava golpeando o ar na direção antiga. Ele só voltava a virar para o jogador se o herói se afastasse o suficiente para forçá-lo a caminhar novamente.

A variável `Facing` só estava sendo atualizada dentro das rotinas de deslocamento horizontal (`@WalkLeft` e `@WalkRight`). Como o motor de física é interrompido durante os estados estacionários (`STATE_PREPARING` e `STATE_ATACKING`), o inimigo ficava cego às mudanças de lado do jogador.

```65816
        lda a:VaderCrabStruct::State, y
        cmp #STATE_PREPARING            ; Atualiza direção apenas durante o preparo
        bne @AvaliaEstados
        lda a:VaderCrabStruct::X_Pos, y
        cmp BigHero + BigHeroStruct::X_Pos
        bcc @OlhaDireitaPreparo
```

Injetamos uma verificação contínua no orquestrador `MoveVaderCrab` que monitora a posição X do herói exclusivamente enquanto o inimigo está em `STATE_PREPARING`. Assim, ele ajusta o `Facing` até o instante em que o golpe começa, mas trava a direção durante `STATE_ATACKING` para evitar giros artificiais no meio do ataque ativo.