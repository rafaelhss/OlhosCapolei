---
layout: post
title: "Sincronismo de Frames de Ataque e Trava de Movimento no BigHero"
date: 2026-11-04
categories: snes 65816
---

Durante o ataque com armas corpo a corpo, o herói continuava deslizando pelo cenário se o direcional estivesse pressionado e mantinha os sprites de caminhada em vez de exibir as poses de golpe sincronizadas com os frames 0, 1 e 2 da arma.

A rotina `MoveBigHero` lia o joypad (`JOYHELD1`) sem verificar se havia um ataque em andamento, enquanto `DrawBigHero` checava apenas o estado de dano (`HurtTimer`) e o movimento (`Anim_Frame`), ignorando o cronômetro `Melee_Timer` do slot equipado.

```65816
; Bloqueio de movimento em MoveBigHero quando Melee_Timer > 0
jsr LoadActiveWeaponToY
cpy #0
beq @RestoreAndMove
lda a:WeaponStruct::Melee_Timer, y
beq @RestoreAndMove
ply
plx
stz BigHero + BigHeroStruct::Anim_Frame
jmp @ProcessarArrastePipeline
```

Injetamos uma verificação no início de `MoveBigHero` que consulta o `Melee_Timer` da arma ativa; se estiver ativo, zera o `Anim_Frame` (travando os pés) e salta direto para `@ProcessarArrastePipeline`. Em `DrawBigHero`, adicionamos uma sub-árvore que lê o `Melee_Frame` (0, 1 ou 2) da arma ativa e seleciona os layouts `BigHero_Layout_Attack_Frame0/1/2`.