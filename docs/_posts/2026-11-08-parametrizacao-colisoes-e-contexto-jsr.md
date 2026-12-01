---
layout: post
title: "Parametrização de Colisões Múltiplas e Preservação de Registradores após JSR"
date: 2026-11-08
categories: snes 65816
---

Ao introduzir um segundo inimigo (`RapaCrab`) usando a mesma estrutura de dados do `VaderCrab`, surgiram três anomalias: o novo inimigo não sofria dano nem recebia knockback, seus ataques só conectavam após o término da animação, e as pedras arremessadas atravessavam o alvo sem ricochetear.

As rotinas de colisão em `Main.s` (`ApplyDamageToHero`, `ApplyWeaponCollisions` e `ApplyMeleeWeaponCollisions`) estavam hardcoded para ler apenas a WRAM fixa do `VaderCrab`. Além disso, ao parametrizar as rotinas, chamadas internas via `jsr` alteravam os registradores de índice `X` e `Y` sem restaurá-los, e desvios condicionais sem salto de saída faziam o fluxo pular a inversão de velocidade da pedra.

```65816
        ; Loop limpo usando macro .repeat do ca65 e cache na Direct Page
        ldy #.loword(RapaCrab)
        sty z:DP_ENEMY_STRUCT_PTR
        .repeat 5, I
            ldy #.loword(.ident(.sprintf("Weapon%c", $41 + I)))
            jsr ApplyWeaponCollisions
        .endrepeat
```

Substituímos as referências fixas por endereçamento indexado dinâmico alimentado por um ponteiro central na Direct Page (`z:DP_ENEMY_STRUCT_PTR`), re-sincronizamos `X` e `Y` após cada chamada `jsr` e unificamos a saída das colisões de projéteis em um rótulo obrigatório (`@ForcaRicochete`) para garantir a inversão de vetor por complemento de dois.