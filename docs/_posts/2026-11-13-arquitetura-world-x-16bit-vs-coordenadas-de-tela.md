---
layout: post
title: "Coordenadas de Mundo em 16-bit (World_X) vs. Coordenadas Locais de Tela (8-bit)"
date: 2026-11-13
categories: snes 65816
---

Ao tentar fazer o cenário rolar em uma fase longa (2048 pixels) usando apenas `X_Pos` de 8-bit (`0..255`), entidades deixadas para trás sofriam underflow e reapareciam na borda direita. Quando tentamos manter uma estrutura híbrida — armazenando `World_X` em 16-bit e projetando `X_Pos = World_X - Camera_X` em 8-bit — surgiram dessincronizações entre rotinas de IA (`Target_Attack_X`), evasão e renderização na OAM (sprites fora da tela com `X_Pos = $FF` desenhando fragmentos cortados na borda esquerda).

O processador 65816 opera nativamente em 16-bit (`.a16`), mas o hardware de sprites da PPU trabalha com coordenadas de tela de 8-bit (mais o 9º bit na High OAM Table). Manter duas fontes de verdade para a posição horizontal da mesma entidade exige sincronização constante entre lógica de combate, movimentação e projeção de câmera, aumentando a complexidade e o risco de bugs.

```65816
; Cálculo de projeção de mundo para tela (Camera como lente de renderização)
rep #$20
.a16
lda a:EntityStruct::World_X, x
sec
sbc Camera_X            ; Screen_X = World_X - Camera_X
cmp #256
bcs @SkipOffscreenDraw  ; Fora da janela [0..255]: não envia para OAMMIRROR
```

Consolidamos a arquitetura de que a abordagem limpa para um Beat 'em Up de rolagem bidirecional (como uma fase de 2048 pixels = 8 telas) é abandonar coordenadas locais de tela na lógica do jogo: todas as entidades, hitboxes, hurtboxes e alvos de IA (`Target_Attack_X`) operam exclusivamente em `World_X` de 16-bit, deixando a subtração `World_X - Camera_X` restrita apenas ao momento de preencher a `OAMMIRROR`.

Regra de ouro: trate a câmera apenas como uma lente na etapa de renderização (`OAMMIRROR`); toda a física, IA de perseguição (catch up) e colisão AABB devem operar sobre uma única coordenada absoluta de mundo em 16-bit.