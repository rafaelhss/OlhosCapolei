---
layout: post
title: "Máquina de Estados Dial-A-Combo em Assembly 65816"
date: 2026-11-03
categories: snes 65816
---

No projeto OlhosCapolei, o sistema de combate precisava evoluir de golpes isolados para uma sequência rítmica de 4 hits (Dial-A-Combo) controlada pelo botão Y em `BigHero.s`, sem gerar estados órfãos ou interromper frames de animação abruptamente durante o movimento do protagonista.

Na arquitetura 65816, gerenciar inputs contínuos diretamente durante a execução de um ataque causa dessincronização se não houver uma trava física e um buffer de tolerância isolados na estrutura do personagem (`BigHeroStruct`), além do risco de corromper o índice gráfico `X` da `OAMMIRROR` durante os cálculos de estado.

```65816
; Verifica janela de aceite e agenda o próximo hit no buffer
lda [DP_HERO_DATA_PTR], #BigHeroStruct::Attack_Duration
beq @FreshAttack
lda [DP_HERO_DATA_PTR], #BigHeroStruct::Combo_Timer
beq @IgnoreInput
lda #$01
sta a:[DP_HERO_DATA_PTR], #BigHeroStruct::Combo_Buffered
```

Implementamos três variáveis de controle na RAM do herói (`Combo_Step`, `Combo_Timer` e `Attack_Duration`) somadas a uma flag interna `Combo_Buffered`. Quando o jogador aperta Y dentro da janela ativa do `Combo_Timer`, o próximo golpe é agendado e disparado apenas quando o `Attack_Duration` atual zera, avançando o `Combo_Step` (0 a 3) e atualizando o `Anim_Variation` da arma com preservação estrita do registrador `X` via `phx`/`plx`.

Regra de ouro: Separe sempre a janela de leitura de input (`Combo_Timer`) da trava física de execução (`Attack_Duration`) usando uma flag de agendamento, garantindo transições limpas entre os passos do combo e respeitando o bloqueio atômico de `HurtTimer`.