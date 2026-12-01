---
layout: post
title: "Modularização da Física de Inimigos e Eliminação de Saltos Longos no 65816"
date: 2026-11-08
categories: snes 65816
---

A sub-rotina monolítica `ApplyEnemyPhysics` havia crescido excessivamente ao concentrar cálculo de quadrantes de alvo, evasão de colisão corporal e movimentação padrão no mesmo bloco de código. Esse acúmulo de responsabilidades dificultava a leitura do fluxo lógico, complicava a manutenção de regras específicas de perseguição e exigia o uso constante de saltos relativos longos (`brl`) para atravessar blocos extensos.

Na arquitetura 65816, instruções de desvio condicional padrão (`beq`, `bcc`, `bcs`) possuem alcance limitado a um deslocamento com sinal de 8 bits (-128 a +127 bytes). Quando uma única `.proc` acumula muitas ramificações internas, os alvos ficam fora desse alcance, obrigando o uso de `brl` (16 bits) e tornando o controle de fluxo poluído e mais custoso para manter.

```65816
.proc ApplyEnemyPhysics
        sty z:DP_ENEMY_STRUCT_PTR
        lda a:VaderCrabStruct::State, y
        cmp #STATE_RESTING
        beq @Aborta

        jsr GetTargetSector       ; 1. Calcula alvo no quadrante
        jsr HandleBodyEvasion     ; 2. Retorna Carry SET se evadiu
        bcc @FisicaPadrao
        rts
@FisicaPadrao:
        jsr HandleNormalPhysics   ; 3. Aproximação padrão
@Aborta:
        rts
.endproc
```

Transformamos a `ApplyEnemyPhysics` em um orquestrador enxuto que delega cada etapa via `jsr` para três sub-rotinas especializadas: `GetTargetSector` (cálculo de offsets dos quatro quadrantes ao redor de `BigHero`), `HandleBodyEvasion` (contorno corporal usando a flag Carry como sinalizador de retorno para abortar a física regular) e `HandleNormalPhysics` (aproximação nos eixos X e Y até engajar `STATE_PREPARING`).

Regra de ouro: divida rotinas extensas de IA e física em sub-rotinas coesas usando `jsr`/`rts` e flags do processador (como o Carry) para comunicação de estado; isso mantém os desvios locais curtos e isola cada regra de comportamento para ajustes futuros.