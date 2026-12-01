---
layout: post
title: "Prevenindo Crash de CPU na Multiplicação por 6 Usando Direct Page"
date: 2026-11-01
categories: snes 65816
---

Ao apertar o botão de ataque (`Y_BUTTON`) para iniciar a sequência de golpes, o jogo travava completamente em loop infinito ou executava instruções inválidas.

A causa raiz estava no cálculo do índice da `Combo_Data_Table` (6 bytes por entrada). O código somava repetidamente um campo longo de estrutura na WRAM (`adc BigHero + BigHeroStruct::Combo_Step`) com o acumulador em 8 bits (`.a8`), gerando corrupção de registradores e leitura de lixo na ROM.

```65816
lda BigHero + BigHeroStruct::Combo_Step
sta z:DP_TEMP_00        ; Salva na Direct Page
asl                     ; A = Combo_Step * 2
clc
adc z:DP_TEMP_00        ; A = Combo_Step * 3
asl                     ; A = Combo_Step * 6
rep #$10
.i16
and #$00FF
tax                     ; Transfere offset limpo para X (16-bit)
```

Substituímos as somas longas na WRAM por deslocamentos de bits (`asl`) e uma soma rápida utilizando uma variável temporária na *Direct Page* (`z:DP_TEMP_00`), limpando o byte superior do acumulador antes de transferir o resultado para o índice X de 16 bits.

Regra de ouro: realize cálculos de indexação de tabelas usando variáveis na *Direct Page* e deslocamentos de bits em vez de operar diretamente sobre endereços longos da WRAM.