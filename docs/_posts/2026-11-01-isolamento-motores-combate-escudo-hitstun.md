---
layout: post
title: "Isolamento de Motores de Combate e Escudo de Hitstun Anti-Double Hit"
date: 2026-11-01
categories: snes 65816
---

No sistema de combate do OlhosCapolei, existiam três problemas críticos de gameplay: a mistura de lógicas entre armas corpo a corpo e arremessáveis (fazendo o Martelo ativar timers de combo), a manipulação acidental de armas caídas no chão durante o drop e a ocorrência de múltiplos hits consecutivos causados por frames atrasados da garra do inimigo VaderCrab.

A falta de separação entre o roteamento de projéteis e o motor temporal de combos gerava conflitos de estado na struct da arma, enquanto a ausência de uma verificação imediata de invulnerabilidade permitia que a colisão AABB processasse o mesmo ataque em frames subsequentes.

```65816
; Primeira linha de ApplyDamageToHero: Escudo atômico de Hitstun
.proc ApplyDamageToHero
    lda BigHero + BigHeroStruct::HurtTimer
    beq DamageHero_CheckVaderHitbox
    rts
```

Separamos o comportamento no gatilho do `Y_BUTTON` restringindo o motor `UpdateMeleeCombo` estritamente à Wood (`WEAPON_ID_WOOD = 3`) e direcionando o Hammer (`WEAPON_ID_HAMMER = 7`) e a Pedra para `ProcessWeaponAttack` (limpando o inventário). Além disso, travamos a manipulação de armas com `cmp #WEAPON_STATE_EQUIPPED` e inserimos a leitura imediata de `HurtTimer` na primeira linha de `ApplyDamageToHero` para abortar colisões caso o herói já esteja em estado de dano.

Regra de ouro: mantenha motores de física de projéteis e timers de combo isolados por ID de arma, e sempre valide o `HurtTimer` antes de executar qualquer cálculo de colisão AABB contra o jogador.