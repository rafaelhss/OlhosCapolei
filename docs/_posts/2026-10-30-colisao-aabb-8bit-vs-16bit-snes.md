---
layout: post
title: "Por que colisões AABB em 16 bits falham ao ler structs de 8 bits no 65816"
date: 2026-10-30
categories: snes 65816
---

Ao implementar a colisão centralizada entre projéteis e inimigos na `Main.s`, a rotina parecia ignorar completamente o impacto: a pedra atravessava o `VaderCrab` sem disparar o hitstun ou o ricochete no hardware real.

A causa raiz estava na alternância para o modo de acumulador de 16 bits (`rep #$20`) para testar limites de hurtbox definidos como `.byte` (8 bits). No processador 65816, executar um `lda` em modo `.a16` lê o byte alvo na RAM e também o byte vizinho imediatamente superior como parte alta do registrador. Mesmo aplicando máscaras de bits depois, a leitura inicial já misturava dados adjacentes da estrutura, corrompendo as comparações de limite (`cmp`).

```65816
; Colisão AABB puramente em 8 bits (.a8)
lda WeaponA + WeaponStruct::X_Pos
clc
adc #16                             ; Largura do projétil
cmp VaderCrab + VaderCrabStruct::Hurtbox_X1
bcc @NoCollision                    ; Se X2 < X1, sem colisão
beq @NoCollision

lda WeaponA + WeaponStruct::X_Pos
cmp VaderCrab + VaderCrabStruct::Hurtbox_X2
bcs @NoCollision                    ; Se X1 >= X2, sem colisão
```

Para resolver o problema de forma definitiva, mantivemos o motor de colisão operando estritamente em 8 bits (`.a8`), alinhado ao tamanho real dos campos das structs. Além disso, centralizamos a checagem na `Main.s` (padrão Capcom/Konami) após todas as atualizações de movimento para evitar atrasos de 1 frame entre hitboxes e hurtboxes.

Regra de ouro: se as coordenadas e caixas delimitadoras das entidades ocupam 1 byte na WRAM, processe a matemática AABB em 8 bits para evitar vazamento de memória vizinha.