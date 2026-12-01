---
layout: post
title: "Encapsulamento e Separação de Responsabilidades entre Herói e Arma"
date: 2026-10-30
categories: snes 65816
---

Durante a estruturação das rotinas de coleta (botão X) e arremesso (botão Y), surgiu um acoplamento indevido onde o módulo `Weapon.s` estava verificando a proximidade do jogador e limpando diretamente o campo `Current_Weapon_ID` dentro da struct do `BigHero` após o disparo.

Misturar a gestão de inventário e leitura de controles dentro da rotina de física das armas cria dependência rígida entre os módulos, dificultando a reutilização da física do mundo por outras entidades e espalhando a lógica de estado do jogador por arquivos diferentes.

```65816
; Em BigHero.s (Tratamento do botão Y e inventário local)
lda BigHero + BigHeroStruct::Current_Weapon_ID
cmp #WEAPON_ID_ROCK
bne @DispararAtaqueComum
lda #WEAPON_ID_UNARMED
sta BigHero + BigHeroStruct::Current_Weapon_ID ; Herói limpa o próprio bolso
@DispararAtaqueComum:
jsr ProcessWeaponAttack                          ; Arma assume apenas a física
```

Reorganizamos o fluxo dividindo os papéis com constantes explícitas (`WEAPON_STATE_EQUIPPED`, `WEAPON_STATE_GROUND`, `WEAPON_STATE_THROWN`): a rotina `CheckWeaponPickup` e o consumo do item no inventário passaram para `BigHero.s`, enquanto `Weapon.s` ficou responsável apenas por aplicar os vetores de velocidade e gravidade da pedra no cenário.