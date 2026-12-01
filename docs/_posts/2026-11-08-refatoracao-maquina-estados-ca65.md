---
layout: post
title: "Refatorando Rotinas Monolíticas de IA e Gráficos no CA65"
date: 2026-11-08
categories: snes 65816
---

As rotinas principais de controle do inimigo (`MoveVaderCrab` e `DrawVaderCrab`) haviam se tornado procedimentos gigantescos, acumulando a máquina de estados, o motor de física, o cálculo de hitboxes, o chaveamento de tabelas gráficas e a escrita na OAM em um único escopo. Isso dificultava a leitura, a manutenção e o controle seguro de registradores e desvios no montador.

No processador 65816, procedimentos extensos elevam o risco de conflitos entre modos de 8 e 16 bits (`.a8`/`.a16`) e estouram facilmente o limite curto das instruções de desvio relativo condicional. Quebrar a lógica em procedimentos menores (`.proc`) isola as responsabilidades sem alterar os ponteiros de estrutura passados pela pilha (`lda 3,s` -> `tay`).

```65816
; Orquestrador enxuto delegando responsabilidades para sub-rotinas
@ProcessIA:
        lda a:VaderCrabStruct::State, y
        cmp #STATE_ATACKING
        bne @CheckPreparing
        jsr UpdateAttackingState
        bra @ApplyMovement
```

Transformamos `MoveVaderCrab` e `DrawVaderCrab` em orquestradores enxutos que apenas leem o contexto inicial e delegam tarefas específicas para sub-rotinas dedicadas, como `UpdateAttackingState`, `UpdatePreparingState`, `ApplyEnemyPhysics`, `ResolveAnimationFrame` e `GetAnimationTablePointer`.

Regra de ouro: mantenha os procedimentos principais atuando apenas como despachantes de fluxo e isole cada estado ou etapa gráfica em sua própria sub-rotina `.proc` preservando o registrador de índice `Y`.