---
layout: post
title: "Bug de Truncamento 8-Bit em Comparações AABB de 16 Bits no 65816"
date: 2026-12-01
categories: snes 65816
---

Na rotina `ApplyMeleeWeaponCollisions`, os golpes corpo a corpo funcionavam normalmente no início da fase, mas deixavam de registrar acertos assim que o jogador avançava além dos primeiros 256 pixels horizontais do cenário (`X_Pos >= $0100`), mesmo com a *hitbox* e a *hurtbox* visivelmente sobrepostas.

Embora as coordenadas horizontais `Hitbox_X1`, `Hitbox_X2`, `Hurtbox_X1` e `Hurtbox_X2` estivessem definidas como `.word` (16 bits) e o acumulador estivesse configurado em modo 16 bits (`rep #$20`), o código aplicava uma máscara `and #$00FF` antes de comparar os valores no eixo X. Isso apagava o byte superior das coordenadas, fazendo o motor comparar apenas o resto da divisão por 256 e quebrando a detecção de colisão após a primeira tela.

```65816
    rep #$20
    .a16

    ; Eixo X comparado em 16-bit completo (sem máscara and #$00FF)
    lda a:WeaponStruct::Hitbox_X2, y
    sta $00
    lda a:MeleeCrabStruct::Hurtbox_X1, x
    cmp $00
    bcc :+
    jmp MeleeNoCollision
```

Removemos a instrução `and #$00FF` das leituras de `Hitbox_X1`, `Hitbox_X2`, `Hurtbox_X1` e `Hurtbox_X2` dentro do bloco `@StartAABB` de `ApplyMeleeWeaponCollisions`, mantendo a máscara de 8 bits apenas para as coordenadas do eixo Y, que ocupam um único byte.

Regra de ouro: ao operar em modo `.a16` (`rep #$20`), nunca aplique `and #$00FF` em variáveis `.word` de coordenadas horizontais de fase, sob risco de limitar toda a lógica de colisão a uma janela de 256 pixels.