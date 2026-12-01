---
layout: post
title: "Colisão AABB por Exclusão em 16 bits e Física de Knockback no SNES"
date: 2026-10-28
categories: snes 65816
---

Para detectar quando o ataque do inimigo (`VaderCrab`) atingia o jogador (`BigHero`), precisávamos cruzar a Hitbox de ataque com a Hurtbox de 32x64 pixels do herói e aplicar uma reação física de empurrão sem que o personagem atravessasse as bordas da tela ou sofresse dano infinito.

No processador 65816, tentar provar a intersecção de retângulos diretamente exige várias comparações matemáticas em sequência. Além disso, operar coordenadas de tela em 8 bits pode gerar bugs de estouro (underflow/overflow) nas bordas da tela, e não desativar a vulnerabilidade imediatamente faz o jogador receber dano contínuo a cada frame.

```65816
rep #$20                ; Transiciona o Acumulador para 16 bits (.a16)
.a16
lda VaderCrab + VaderCrabStruct::Hitbox_X2
and #$00FF              ; Isola o byte baixo limpando lixo do registrador
sta $00
lda BigHero + BigHeroStruct::Hurtbox_X1
and #$00FF
cmp $00
bcs @NoCollision        ; Se Hurtbox_X1 >= Hitbox_X2, aborta imediatamente
```

Implementamos o algoritmo AABB por exclusão (separação de eixos) chaveando temporariamente o acumulador para 16 bits (`rep #$20` e `and #$00FF`) para abortar o teste assim que qualquer eixo não se toca. Ao confirmar o impacto, o código zera `Hurtbox_Active` e chama `TriggerHeroDamageEffect`, que lê o `Facing` do inimigo para aplicar um empurrão de 16 pixels travado nos limites `SCREEN_LEFT` e `SCREEN_RIGHT`.

Regra de ouro: em sistemas 65816, sempre use curto-circuito por exclusão em 16 bits para colisões AABB e acople o filtro de bordas de tela diretamente na rotina de knockback.