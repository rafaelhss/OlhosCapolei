---
layout: post
title: "Implementação de Dial-A-Combo com Janela de Buffer e Knockback Progressivo no 65816"
date: 2026-10-31
categories: snes 65816
---

Precisávamos expandir o sistema de combate desarmado do personagem `BigHero` além de um único golpe simples, permitindo uma cadeia sequencial de quatro ataques (Jab 1, Jab 2, Cruzado e Finalizador) com respostas físicas escalonadas no inimigo `VaderCrab`, mantendo estritamente a padronização de desvios com labels locais e globais.

Na arquitetura do 65816 operando com acumulador em 8-bit (`.a8`) e registradores de índice em 16-bit (`.i16`), o controle de sequência de golpes exige sincronizar o tempo físico de animação ativa com a leitura de borda do controle (`JOYTRIGGER1`). Sem separar o bloqueio físico da janela de aceitação de entrada, o jogador ou dispara todos os golpes no mesmo frame ou perde o encadeamento entre animações.

```65816
; Controle de estados e relógios na BigHeroStruct
Combo_Step          .byte   ; 0=Nenhum, 1=Jab1, 2=Jab2, 3=Cruzado, 4=Finalizador
Combo_Timer         .byte   ; Janela decrescente (COMBO_BUFFER_WINDOW = 25)
Combo_Lockout       .byte   ; Trava física da animação de ataque ativa

; Decaimento frame a frame e reset seguro da string
lda BigHero + BigHeroStruct::Combo_Timer
beq @ResetComboStep
dec BigHero + BigHeroStruct::Combo_Timer
bne @PickupDone
@ResetComboStep:
lda BigHero + BigHeroStruct::Combo_Lockout
bne @PickupDone
stz BigHero + BigHeroStruct::Combo_Step
```

Estendemos a `BigHeroStruct` em `GameConstants.inc` com três contadores de 8-bit (`Combo_Step`, `Combo_Timer` e `Combo_Lockout`). Em `BigHero.s`, refatoramos `CheckAttackButton` para validar primeiro se `Combo_Lockout` está zerado antes de avançar `Combo_Step`, recarregando o buffer (`COMBO_BUFFER_WINDOW`) a cada etapa e zerando-o no golpe finalizador. No `Main.s`, criamos `ApplyHeroComboCollisions` e `ProcessVaderKnockback` para ler o `Combo_Step` ativo no momento do impacto AABB e aplicar valores progressivos de `HurtTimer` (de 12 até 40 frames) e empurrão horizontal (`X_Pos`) respeitando os limites de tela (`SCREEN_LEFT` e `SCREEN_RIGHT`).

Regra de ouro: separe sempre o contador de trava da animação (`Lockout`) do contador de tolerância de input (`Buffer Timer`), garantindo que o estado do combo só seja zerado quando ambos expirarem, e elimine desvios anônimos (`+`/`-`) em favor de labels locais (`@Label`) para manter máquinas de estado legíveis.