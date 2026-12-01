---
layout: post
title: "Erro Illegal Addressing Mode com STZ e DEC Indexados por Y no 65816"
date: 2026-10-31
categories: snes 65816
---

Durante a refatoração das rotinas de arma e colisão em `Weapon2.s` e `Main.s`, o montador `ca65` interrompeu a build com o erro `Illegal addressing mode` nas linhas que tentavam zerar flags ou decrementar timers diretamente nos campos de uma struct de arma na WRAM apontada pelo registrador `Y`.

Na arquitetura do processador 65816, as instruções `STZ` (Store Zero) e `DEC` (Decrement Memory) não possuem suporte em hardware para o modo de endereçamento absoluto indexado por `Y` (`endereço, y`). Embora `stz VariavelGlobal` e `stz endereço, x` existam no conjunto de instruções, tentar combinar `stz` ou `dec` com `, y` é uma operação inválida que o assembler rejeita.

```65816
        ; Incorreto (Ilegal no 65816):
        ; stz a:WeaponStruct::Hitbox_Active, y
        ; dec a:WeaponStruct::Melee_Timer, y

        ; Correto (Via acumulador com prefixo absoluto a:):
        lda a:WeaponStruct::Melee_Timer, y
        sec
        sbc #$01
        sta a:WeaponStruct::Melee_Timer, y
```

Substituímos todas as escritas diretas de zero indexadas por `Y` pelo carregamento explícito de `#$00` no acumulador seguido de `sta a:WeaponStruct::Campo, y`, e trocamos o `dec` indexado por `Y` pela subtração padrão via acumulador (`lda` / `sec` / `sbc #$01` / `sta`).

**Regra de ouro:** No 65816, nunca use `STZ` ou `DEC` em endereços indexados pelo registrador `Y`; passe sempre pelo acumulador (`A`) utilizando o prefixo absoluto `a:`.