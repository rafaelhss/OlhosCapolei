---
layout: post
title: "Colisão de Profundidade no Eixo Y para Combate Beat 'em Up"
date: 2026-12-01
categories: snes 65816
---

Mesmo após corrigir o cálculo horizontal de 16 bits, ataques corpo a corpo visivelmente alinhados em perspectiva falhavam porque a verificação AABB tradicional exigia sobreposição estrita entre os retângulos verticais (`Hitbox_Y1..Y2` e `Hurtbox_Y1..Y2`), fazendo o golpe passar no vão entre inimigos próximos no cenário.

Em jogos *Beat 'em Up* com perspectiva 2.5D, o eixo X mede o alcance lateral do golpe, mas o eixo Y representa a profundidade dos personagens no chão. Como o herói (`BigHero`) e os inimigos (`MeleeCrabStruct`) possuem exatamente 64 pixels de altura, o alinhamento da base dos pés (`Y_Pos + 64`) resume-se à diferença direta entre suas posições `Y_Pos`.

```65816
    sep #$20
    .a8

    ; Distância absoluta |Enemy_Y - Hero_Y| <= DEPTH_TOLERANCE
    lda a:MeleeCrabStruct::Y_Pos, x
    sec
    sbc BigHero + HeroStruct::Y_Pos
    bcs @PositiveDiff           ; Já é positivo se Enemy_Y >= Hero_Y
    eor #$FF                    ; Complemento de 2 para inverter sinal negativo
    inc A
@PositiveDiff:
    cmp #DEPTH_TOLERANCE + 1    ; Verifica se está dentro da faixa de 12px
    bcc @MeleeConfirmouImpacto
    jmp MeleeNoCollision
```

Substituímos a comparação de caixa vertical em `ApplyMeleeWeaponCollisions` pelo cálculo da distância absoluta entre `MeleeCrabStruct::Y_Pos` e `BigHero::Y_Pos` em 8 bits, utilizando complemento de 2 (`eor #\$FF` seguido de `inc A`) quando a subtração resulta em valor negativo e validando contra a constante `DEPTH_TOLERANCE = 12`.

Regra de ouro: separar o alcance horizontal (16 bits) da tolerância de profundidade vertical (8 bits) torna o combate 2.5D mais natural e evita falhas de detecção causadas pela altura dos sprites.