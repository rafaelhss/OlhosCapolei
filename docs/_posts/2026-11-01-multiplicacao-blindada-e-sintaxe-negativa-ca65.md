---
layout: post
title: "Indexação Segura de Tabelas na ROM e Sintaxe de Negativos no ca65"
date: 2026-11-01
categories: snes 65816
---

Para ler os parâmetros de cada golpe do combo de 4 hits na `Combo_Data_Table` (6 bytes por linha) e posicionar os quatro blocos de 16x16 da madeira na OAM, precisamos calcular offsets dinâmicos e declarar coordenadas relativas negativas nas tabelas da ROM.

Multiplicar o passo do combo usando campos longos da WRAM diretamente pode causar estouros e travamentos na leitura, enquanto escrever literais negativos puros como `-32` em diretivas `.byte` gera erros de montagem e truncamento de expressão no `ca65`. Além disso, usar o registrador `Y` simultaneamente como ponteiro da struct na WRAM e contador de loop da OAM corrompia a leitura dos sprites.

```65816
; Tabela na ROM usando clipping explícito para negativos no ca65
Weapon_Layout_Wood_Hit0:
    .byte 8, <( -16), $48, $30

; Multiplicação blindada na Direct Page (Step * 6)
        lda a:WeaponStruct::Melee_Frame, y
        sta z:DP_TEMP_00
        asl                     ; Step * 2
        clc
        adc z:DP_TEMP_00        ; Step * 3
        asl                     ; Step * 6
        and #$00FF
        tax
```

Resolvemos a indexação fazendo o deslocamento puro na Direct Page (`z:DP_TEMP_00`) em 8-bit e limpando a parte alta com `and #$00FF` antes de transferir para `X` em 16-bit (`tax`). Nas tabelas da ROM, aplicamos a sintaxe `<( -X )` para todos os offsets negativos e salvamos o ponteiro do slot da arma em `z:DP_WEAPON_POOL_PTR` antes de usar `Y` no loop da OAM.

Regra de ouro: no `ca65`, sempre proteja bytes negativos com `<( -valor )` e faça cálculos de offset de tabelas usando variáveis temporárias na Direct Page antes de transferir para índices de 16-bit.