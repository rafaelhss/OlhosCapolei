---
layout: post
title: "Implementando um Sistema Dial-A-Combo de 4 Hits no SNES (65816)"
date: 2026-10-31
categories: snes 65816
---

Precisávamos implementar um sistema de combate corpo a corpo estilo beat 'em up (Dial-A-Combo de 4 golpes: Jab 1, Jab 2, Cruzado e Finalizador) para o personagem principal (`BigHero`) quando ele estivesse desarmado (`WEAPON_ID_UNARMED`). O desafio era encadear os inputs do botão `Y` dentro de uma janela de tempo específica, alternar as matrizes de animação de 8 blocos e aplicar diferentes intensidades de *hitstun* e *knockback* no inimigo (`VaderCrab`) sem interferir na lógica existente de armas equipadas.

Na arquitetura 65816, gerenciar estados encadeados e detecção de colisão exige alternar explicitamente entre os modos de acumulador de 8 bits (`sep #$20`) para manipular contadores de estado e timers, e 16 bits (`rep #$20`) para ler os inputs do controle (`JOYTRIGGER1`) e calcular os limites espaciais das caixas de colisão (AABB). Além disso, sem um controle atômico sobre a ativação da *hitbox*, um único golpe poderia registrar múltiplos impactos consecutivos ao longo dos frames em que os retângulos permanecessem sobrepostos.

```65816
; Avança o passo do combo e renova a janela de buffer (8-bit A)
inc BigHero + BigHeroStruct::Combo_Step
lda #COMBO_BUFFER_WINDOW
sta BigHero + BigHeroStruct::Combo_Timer
lda #$01
sta BigHero + BigHeroStruct::Hitbox_Active
```

Para resolver isso, dividimos a lógica entre `BigHero.s` e `Main.s`. Em `BigHero.s`, criamos uma máquina de estados controlada por `Combo_Step` (1 a 4) e `Combo_Timer` (25 frames de janela), atualizando o ponteiro `DP_HERO_LAYOUT_PTR` no pipeline de renderização `DrawBigHero` conforme o estágio atual do combo. Em `Main.s`, criamos a rotina `ApplyHeroComboCollisions`, que projeta a *hitbox* em 16 bits de acordo com a direção (`Facing`) do herói, valida a intersecção contra a *hurtbox* do `VaderCrab`, desativa imediatamente `Hitbox_Active` após o primeiro impacto confirmado e aplica o *hitstun* e o empurrão (`AplicarKnockbackAoVader`) correspondentes a cada golpe da sequência.

A regra de ouro consolidada nesta implementação é sempre desativar a flag `Hitbox_Active` no exato frame em que a colisão AABB é confirmada, garantindo que cada passo da *combo string* conecte apenas uma vez e respeite a progressão de *hitstun* e *knockback* definida para cada golpe.