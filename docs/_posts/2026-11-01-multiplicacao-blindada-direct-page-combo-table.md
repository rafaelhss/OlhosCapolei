---
layout: post
title: "Indexação Segura de Tabelas de Combo via Direct Page no 65816"
date: 2026-11-01
categories: snes 65816
---

Ao tentar calcular o deslocamento de 6 bytes por linha para ler a `Combo_Data_Table` na ROM durante os ataques corpo a corpo, somas diretas envolvendo campos longos de structs na WRAM causavam leitura incorreta de dados, resultando em loops infinitos e travamentos de hardware no SNES.

Misturar aritmética de endereçamento de 16-bit com campos da WRAM sem isolar os bytes superiores contaminava o registrador de índice `X`, apontando para regiões inválidas da memória ao buscar os parâmetros de cada golpe.

```65816
; Multiplicação por 6 isolada na Direct Page (Step * 6)
lda BigHero + BigHeroStruct::Combo_Step
sta z:DP_TEMP_00
asl
clc
adc z:DP_TEMP_00
asl
rep #$10
.i16
and #$00FF
tax
```

Isolamos a matemática de deslocamento inteiramente na Direct Page utilizando registradores de 8-bit (`asl`, `clc`, `adc`) sobre uma variável temporária (`z:DP_TEMP_00`) e limpando o byte alto com `and #$00FF` antes de transferir o resultado para o registrador `X` de 16-bit (`tax`).

Regra de ouro: realize cálculos de indexação de tabelas usando variáveis na Direct Page e sempre mascare o acumulador com `and #$00FF` antes de transferi-lo para um registrador de índice de 16-bit.