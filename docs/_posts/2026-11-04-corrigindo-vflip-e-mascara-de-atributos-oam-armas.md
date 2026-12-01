---
layout: post
title: "Corrigindo o V-Flip Acidental e a Máscara de Atributos OAM nas Armas"
date: 2026-11-04
categories: snes 65816
---

Durante o desenvolvimento do sistema de renderização de armas em `Weapon.s` (`DrawDroppedWeapon`), os itens coletáveis estavam sendo desenhados de cabeça para baixo na tela e não obedeciam à hierarquia visual esperada, tanto no caminho rápido (*Fast Path*) quanto no laço de múltiplos tiles (*Multi-Tile Loop*).

A causa raiz estava na instrução `ora #$F0` aplicada ao terceiro byte da estrutura OAM (`VHOOPPPN`). No hardware do SNES, os bits altos `$F0` (`1111 0000`) forçam simultaneamente o Bit 7 (V-Flip = 1, invertendo o sprite verticalmente), o Bit 6 (H-Flip = 1, espelhando horizontalmente de forma fixa) e os Bits 5 e 4 (Prioridade = `11`, nível máximo).

```65816
@ApplyGroundBack:
        lda z:DP_TEMP_00
        and #$CF            ; Limpa apenas os bits 4 e 5 (prioridade)
        ora #$10            ; Injeta Prioridade 1 (atrás do herói)
        sta z:DP_TEMP_00
        bra @CheckFacing

@MultiApplyHardwareFlip:
        lda z:DP_TEMP_00
        eor #$40            ; Inverte estritamente o Bit 6 (H-Flip)
        sta z:DP_TEMP_00
```

Removemos a máscara `ora #$F0` e implementamos o chaveamento cirúrgico de bits baseado no estado da arma: usamos `and #$CF` seguido de `ora #$10` para colocar armas no chão em Prioridade 1, e `ora #$30` para armas equipadas em Prioridade 3. Além disso, isolamos o espelhamento horizontal utilizando `eor #$40` apenas no Bit 6 quando o herói muda de direção.

Regra de ouro: ao manipular o byte de atributos da OAM (`VHOOPPPN`), nunca aplique máscaras genéricas como `$F0` que sobrescrevem os bits de flip (`$80` e `$40`); isole e modifique estritamente os bits de prioridade (`$30`) e direção (`$40`).