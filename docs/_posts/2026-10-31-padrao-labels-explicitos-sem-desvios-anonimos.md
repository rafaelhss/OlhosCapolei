---
layout: post
title: "Padrão de Engenharia: Rótulos Semânticos vs Desvios Anônimos"
date: 2026-10-31
categories: snes 65816
---

Nas primeiras versões das rotinas de atualização de timers (`UpdateProjectiles`) e verificação de colisões (`ApplyMeleeWeaponCollisions`), utilizamos rótulos anônimos (`:+`, `:-`) para saltos condicionais curtos. Em um código complexo que gerencia múltiplos eixos de colisão AABB e contadores simultâneos, essa prática dificulta a leitura e a depuração em hardware.

O uso de labels relativos sem nome impede o rastreamento claro no mapa de símbolos gerado pelo assembler e aumenta o risco de saltos apontarem para o destino errado durante refatorações de blocos intermediários.

```65816
        lda a:WeaponStruct::Combo_Buffer_Timer, y
        beq @CheckMeleeTimer
        dec a:WeaponStruct::Combo_Buffer_Timer, y

@CheckMeleeTimer:
        lda a:WeaponStruct::Melee_Timer, y
        bne @AvançarAnimacaoMelee
```

Substituímos todos os desvios anônimos por rótulos locais explícitos e descritivos (como `@CheckMeleeTimer`, `@CheckTargetHurtTimer` e `@CheckVerticalAxis`), garantindo que cada instrução de desvio (`beq`, `bne`, `bcc`, `bcs`) aponte para um destino semântico único dentro da procedure (`.proc`).

Mantenha a disciplina de nomear explicitamente cada ponto de salto no Assembly 65816 para preservar a manutenibilidade e a rastreabilidade do código.