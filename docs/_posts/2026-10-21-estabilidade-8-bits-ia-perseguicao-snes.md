---
layout: post
title: "Estabilizando a IA de perseguição em modo 8 bits puro no SNES"
date: 2026-10-21
categories: snes 65816
---

Ao implementar a inteligência artificial para o inimigo seguir o eixo X do herói usando coordenadas de 16 bits e alternância de modos do acumulador (`rep #$20` / `sep #$20`), o inimigo apresentava tremor ao alcançar o jogador e fugia indefinidamente para a direita quando o herói se movia para o lado oposto.

Misturar matemática de 16 bits com rotinas de desenho que leem apenas 8 bits gerava dessincronização entre o tamanho esperado pelo montador e os operandos da CPU, além de problemas de estouro de sinal e vazamento entre blocos condicionais. Como a largura da tela do SNES é de 256 pixels, um único byte de 8 bits (0 a 255) comporta perfeitamente toda a movimentação horizontal e vertical de uma tela fixa.

```65816
.proc MoveEnemy1
    lda InimigoGrande + EnemyStruct::X_Pos
    cmp Hero + HeroStruct::X_Pos
    beq NoEnemyMove         ; Para quando alcança o mesmo X, eliminando o tremor
    bcc MoveEnemyRight      ; Se Inimigo X < Herói X, soma 1
    sec
    sbc #1                  ; Caso contrário, subtrai 1
    sta InimigoGrande + EnemyStruct::X_Pos
NoEnemyMove:
    rts
.endproc
```

Alteramos os campos `X_Pos` das structs para `.byte` (8 bits), removemos todas as trocas de modo `rep #$20` / `sep #$20` das rotinas de movimentação e mantivemos a checagem `beq NoEnemyMove` antes do desvio condicional. Com isso, o montador e o processador operaram em 8 bits alinhados e o inimigo passou a perseguir o herói suavemente em ambas as direções.

Para jogos de tela única sem scroll, manter posições e cálculos inteiramente em 8 bits (`.a8`) evita armadilhas de alinhamento de bytes e simplifica a lógica de decisão.