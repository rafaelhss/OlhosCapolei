---
layout: post
title: "Indexação de Tabelas Não-Potência de 2 com Bitshift (ASL) no 65816"
date: 2026-10-31
categories: snes 65816
---

Ao ler os atributos de cada etapa do combo na `Melee_Combo_Table`, cada registro possuía exatamente 5 bytes de tamanho. Como o processador 65816 não possui uma instrução nativa de multiplicação rápida para calcular o deslocamento (`Combo_Step * 5`) dentro do loop principal de 60 FPS, precisávamos de uma alternativa de baixo custo de ciclos de CPU.

No conjunto de instruções do 65816, a instrução `ASL` (Arithmetic Shift Left) desloca todos os bits do acumulador uma posição para a esquerda, injetando um bit `0` à direita e enviando o bit mais significativo para a flag de Carry. Na prática, cada `ASL` equivale a uma multiplicação exata por 2 executada em poucos ciclos.

```65816
lda a:WeaponStruct::Combo_Step, y  ; Carrega o passo atual
sta z:DP_TEMP_00                  ; Salva copia na Direct Page
asl                               ; Multiplica por 2
asl                               ; Multiplica por 4
clc
adc z:DP_TEMP_00                  ; Soma o valor original (4x + 1x = 5x)
tax                               ; Transfere offset final para X
```

Combinamos dois deslocamentos `ASL` consecutivos para multiplicar o índice por 4 e somamos uma cópia do valor original previamente salva na Direct Page (`z:DP_TEMP_00`), obtendo o deslocamento exato de 5 bytes no registrador `X` para indexar a tabela.

Para indexar estruturas de tamanho ímpar ou fora de potências de 2 em tempo real, combine instruções `ASL` com somas simples via Direct Page.