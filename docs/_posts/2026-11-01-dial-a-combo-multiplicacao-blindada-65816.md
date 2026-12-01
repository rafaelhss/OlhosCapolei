---
layout: post
title: "Dial-A-Combo e Multiplicação Blindada na Direct Page no 65816"
date: 2026-11-01
categories: snes 65816
---

Durante o desenvolvimento do sistema de combate corpo a corpo (Dial-A-Combo) para o pedaço de pau (`WEAPON_ID_WOOD`) no projeto OlhosCapolei, precisávamos indexar uma tabela de dados de 6 bytes por golpe (`Combo_Data_Table`) sem causar travamentos de hardware ou loops infinitos na leitura da ROM.

Na arquitetura 65816 operando com acumulador em 8-bit (`.a8`) e índices em 16-bit (`.i16`), tentar multiplicar passos de combo usando somas diretas com campos longos de structs na WRAM gera lixo nos bits altos do acumulador ao transferir para o registrador de índice `X`, corrompendo o offset de leitura.

```65816
; Multiplicação por 6 isolada na Direct Page (Anti-Crash)
lda a:WeaponStruct::Melee_Frame, y
asl                         ; Step * 2
sta z:DP_TEMP_00
lda a:WeaponStruct::Melee_Frame, y
asl
asl                         ; Step * 4
clc
adc z:DP_TEMP_00            ; (Step * 4) + (Step * 2) = Step * 6
sta z:DP_TEMP_00

rep #$20
.a16
lda z:DP_TEMP_00
and #$00FF                  ; Limpa lixo nos bits altos antes de transferir
tax
sep #$20
.a8
```

A solução consolidada foi executar o deslocamento de bits (`asl` e `adc`) estritamente em 8-bit dentro de uma variável temporária na Direct Page (`z:DP_TEMP_00`), aplicando uma máscara `and #$00FF` em modo 16-bit antes de mover o resultado para `X`. Além disso, isolamos o motor temporal do combo (`UpdateMeleeCombo`) da física de projéteis (`UpdateProjectiles`), garantindo que armas arremessáveis como o Hammer e a Pedra não acionem timers de combo.

Regra de ouro: Nunca indexe tabelas em 16-bit usando resultados matemáticos de 8-bit sem antes sanitizar os bits altos com `and #$00FF` na Direct Page.