---
layout: post
title: "Arquitetura Data-Driven para Dial-A-Combo em Armas Melee"
date: 2026-10-31
categories: snes 65816
---

No projeto OlhosCapolei, toda ação ofensiva ocorre estritamente através de armas equipadas, sem ataques desarmados. Precisávamos implementar um sistema de encadeamento de golpes sequenciais (Dial-A-Combo) para armas melee que gerenciasse janelas de input, duração de animação, hitstun e knockback progressivo de forma isolada para cada slot de arma ativa na WRAM.

Como o motor manipula os slots de armas (`WeaponA`, `WeaponB` e `WeaponC`) via endereçamento indexado pelo registrador `Y`, armazenar os estados do combo na estrutura do herói quebraria o isolamento de entidades. Além disso, hardcoded timers dificultariam o balanceamento de cada etapa do combo.

```65816
; Tabela Data-Driven: Duracao, Buffer, Hitstun, Knockback, Queda_Flag
Melee_Combo_Table:
    .byte 0,  0,  0,  0, $00    ; Step 0: Neutro
    .byte 12, 18, 14,  6, $00    ; Step 1: Golpe 1
    .byte 12, 18, 16,  8, $00    ; Step 2: Golpe 2
    .byte 18, 24, 40, 24, $01    ; Step 3: Finalizador
```

Expandimos a `WeaponStruct` com os campos `Combo_Step` e `Combo_Buffer_Timer` e criamos a `Melee_Combo_Table`. A rotina `ProcessMeleeAttack` verifica se o botão foi pressionado dentro da janela de buffer enquanto o `Melee_Timer` ainda está ativo, avançando o passo e injetando as novas métricas da tabela diretamente no slot da arma em `Y`, enquanto `ApplyMeleeWeaponCollisions` lê os multiplicadores de impacto dessa mesma linha.

Centralizar o progresso do combo na estrutura da própria arma garante que cada objeto gerencie seu estado de forma independente e orientada a dados.