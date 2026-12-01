---
layout: post
title: "Modificação Segura de Structs Indexadas por Y e Saturação de Overflow/Underflow em 8-bit"
date: 2026-11-01
categories: snes 65816
---

Durante a implementação do motor de combos, surgiram falhas de compilação no `ca65` ao tentar limpar ou decrementar campos de structs na WRAM e teletransportes violentos do herói para a extremidade oposta da tela ao desferir golpes com avanço cinético (`X_Pos`).

Na arquitetura 65816, instruções como `STZ endereço, Y` ou `DEC endereço, Y` não existem no modo de endereçamento absoluto indexado por `Y`. Além disso, com o acumulador travado em 8-bit (`.a8`), somar ou subtrair pixels de avanço sem validar o flag de Carry (`C`) faz o registrador capotar de `0` para `255` (underflow) ou de `255` para `0` (overflow), jogando o personagem pelo cenário.

```65816
        ; Decremento seguro de campo indexado por Y
        lda a:WeaponStruct::Melee_Timer, y
        sec
        sbc #1
        sta a:WeaponStruct::Melee_Timer, y

        ; Subtração protegida contra underflow com Carry
        sec
        lda BigHero + BigHeroStruct::X_Pos
        sbc z:DP_TEMP_01
        bcs Hero_Combo_Step_Left_Save
        lda #SCREEN_LEFT
```

Para modificar variáveis indexadas por `Y`, passamos a carregar o valor no acumulador de 8-bit usando o prefixo absoluto `a:`, alterar o valor via `SBC #1` ou `LDA #0` e salvar de volta. Nos avanços horizontais de golpe, adicionamos checagens imediatas de Carry (`BCC` após `ADC` e `BCS` após `SBC`) para saturar a posição nos limites da tela.

Regra de ouro: no 65816 em modo `.a8`, sempre traga dados indexados por `Y` para o acumulador antes de modificá-los e valide o flag de Carry imediatamente após qualquer soma ou subtração de coordenadas.