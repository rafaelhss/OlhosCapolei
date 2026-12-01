---
layout: post
title: "Bug de Deslocamento Duplo (ASL) em Tabelas de Ponteiros .word"
date: 2026-11-08
categories: snes 65816
---

Mesmo utilizando as tabelas de animação originais e validadas, os inimigos passaram a exibir frames trocados durante o jogo, usando a arte de dano (`Hurt`) no lugar da caminhada e alternando poses de preparação de forma aleatória.

Cada entrada na tabela de animações (`Vader_Animation_Table`) ocupa 2 bytes (`.word`), exigindo índices pares (`0`, `2`, `4`, `6`, `8`...). Nossa máquina de estados já estava carregando os offsets multiplicados por dois (ex: `lda #4` para o estado de dano), mas a rotina `@ResolvePointer` aplicava um `asl a` logo em seguida, multiplicando o índice novamente por dois e deslocando a leitura para posições erradas na ROM.

```65816
@Walk0:
        lda #0                  ; Index 0 = Walk Frame 0
        bra @ResolvePointer
@Walk1:
        lda #2                  ; Index 2 = Walk Frame 1
@ResolvePointer:
        sta z:DP_TEMP_00        ; Salva o offset direto sem executar ASL duplicado
```

Removemos a instrução `asl a` redundante e passamos os offsets reais de bytes diretamente na seleção de cada estado, alinhando perfeitamente a leitura dos frames.