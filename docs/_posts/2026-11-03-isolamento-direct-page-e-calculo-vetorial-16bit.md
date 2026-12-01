---
layout: post
title: "Prevenindo corrupção de sprites com ponteiros isolados na DP e matemática 16-bit"
date: 2026-11-03
categories: snes 65816
---

Ao substituir longas cadeias de `cmp/beq` por uma tabela indexada de ponteiros de animação (`Weapon_Wood_Anims_Table`), o jogo passou a exibir sprites corrompidos na tela ou ficar travado no primeiro frame da animação.

A corrupção tinha duas origens: o reuso de variáveis compartilhadas na Direct Page (`z:DP_WEAPON_POOL_PTR`) entre entidades distintas e o uso do registrador `X` (que controla o índice da `OAMMIRROR`) sem salvamento na pilha. Além disso, calcular índices da matriz em modo 8 bits (`.a8`) antes de transferir para registradores de índice de 16 bits (`.i16`) deixava lixo no byte alto do acumulador, causando leituras desalinhadas na ROM.

```65816
phy                             ; Preserva ponteiro da arma
phx                             ; Preserva índice da OAMMIRROR
rep #$20                        ; Abre acumulador em 16 bits (.a16)
.a16
lda a:WeaponStruct::Anim_Variation, x
and #$00FF                      ; Limpa lixo do byte alto
asl                             ; Multiplicação segura em palavra cheia
```

Alocamos ponteiros exclusivos na Direct Page (como `DP_VADER_LAYOUT_PTR`), protegemos `X` e `Y` com `phx/plx` e `phy/ply`, e executamos toda a aritmética de indexação da tabela de vetores em modo `.a16` com máscara `and #$00FF`.