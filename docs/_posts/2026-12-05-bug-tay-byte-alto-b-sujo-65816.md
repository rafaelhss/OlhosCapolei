---
layout: post
title: "Armadilha do 65816: Instrução TAY com Byte Alto B Sujo"
date: 2026-12-05
categories: snes 65816
---

Durante a extração do módulo `HUD.s`, os retratos OAM e os nomes dos inimigos no BG3 passaram a exibir lixo gráfico ou espaços vazios, independentemente de qual inimigo havia sido atingido pelo jogador.

Na arquitetura W65C816, com registradores de índice em 16 bits (`.i16`) e acumulador em 8 bits (`.a8`), instruções como `tay` e `tax` transferem todos os 16 bits do acumulador `C` (`B:A`) para `Y` ou `X`. Como operações anteriores de 16 bits deixavam o byte alto `B` sujo com valores de ponteiros de WRAM, `tay` carregava índices deslocados em centenas de bytes fora das tabelas `Enemy_HUD_Portraits` e `Enemy_HUD_Names`.

```65816
lda a:MeleeCrabStruct::Enemy_Type, y
asl
rep #$20
.a16
and #$00FF                      ; Zera o byte alto (B) antes de TAY
tay
sep #$20
.a8
lda a:Enemy_HUD_Portraits, y
```

Antes de executar `tay` a partir de um cálculo em 8 bits, alternamos temporariamente para `.a16` (`rep #$20`) e aplicamos a máscara `and #$00FF` para limpar o byte alto `B`, garantindo que `Y` receba estritamente o índice de 8 bits esperado.

Regra de ouro: com `.i16` ativo no 65816, nunca execute `tax` ou `tay` a partir de `.a8` sem antes zerar o byte alto `B` do acumulador.

