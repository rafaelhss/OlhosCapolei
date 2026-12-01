---
layout: post
title: "Sanitizacao da WRAM e Inicializacao Data-Driven de Armas no SNES"
date: 2026-11-04
categories: snes 65816
---

Ao adicionar o quinto slot de arma (`WeaponE`, a Corrente), o item passou a nascer como um tile único com lixo gráfico em emuladores mais estritos, voltando ao normal apenas após ser coletado pelo herói.

O problema ocorreu porque os campos de controle de animação (`Melee_Timer`, `Melee_Frame`, `Anim_Variation`) não eram zerados na inicialização. Em emuladores ou hardware real que preenchem a WRAM com valores residuais no boot, o `Melee_Timer` da `WeaponE` iniciava diferente de zero, enganando o motor gráfico para calcular uma animação de golpe no primeiro frame usando dados sujos.

```65816
; Limpeza inicial de 2 em 2 bytes (.a16, .i16) antes de popular a struct
lda #0
ldx #.loword(WeaponA)
@ClearRAMLoop:
        sta a:0, x
        inx
        inx
        cpx #(.loword(WeaponE) + .sizeof(WeaponStruct))
        bcc @ClearRAMLoop
```

Substituímos os blocos manuais repetitivos no `Init.s` por um loop indexado em 16 bits (`rep #$30`) que primeiro zera toda a faixa de memória de `WeaponA` até `WeaponE` e depois copia os 6 bytes iniciais de cada item a partir de uma tabela linear (`Table_Init_Weapons`) na ROM.

Regra de ouro: nunca confie que a WRAM do SNES inicia zerada no boot; sempre execute uma rotina de limpeza antes de popular estruturas de entidades.