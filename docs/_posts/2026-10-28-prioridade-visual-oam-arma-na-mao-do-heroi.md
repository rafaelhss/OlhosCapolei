---
layout: post
title: "Prioridade Visual na OAM: Mantendo a Arma na Frente do Personagem"
date: 2026-10-28
categories: snes 65816
---

Quando o `BigHero` coletava uma arma caída no chão apertando o botão X (`JOYTRIGGER1` com máscara `$0040`), o sprite da arma acoplada aparecia visualmente atrás do peito do personagem em vez de ficar na frente.

No hardware da PPU do SNES, quando dois sprites compartilham a mesma prioridade de camada (Prioridade 3) e ocupam a mesma região na tela, a ordem de sobreposição é definida estritamente pelo índice na tabela OAM: quem é gravado primeiro na `OAMMIRROR` aparece na frente de quem é gravado depois.

```65816
; 1. Injeta o sprite da arma PRIMEIRO na OAMMIRROR (índice menor = frente)
lda BigHero + BigHeroStruct::X_Pos
clc
adc z:$02               ; Soma o offset X da mão (Hero_Hand_Offsets)
sta OAMMIRROR, x
inx
; ... [grava Y, Tile_ID e Atributos da arma] ...

; 2. Inicia o DrawLoop do corpo do herói LOGO DEPOIS (índice maior = trás)
```

Movemos o bloco de acoplamento da arma (que consulta a tabela `Hero_Hand_Offsets` conforme o frame ativo) para ser executado dentro de `DrawBigHero` imediatamente antes do `DrawLoop` do corpo, garantindo que o sprite da arma ocupe um slot anterior na OAM e sobreponha o tronco do herói.