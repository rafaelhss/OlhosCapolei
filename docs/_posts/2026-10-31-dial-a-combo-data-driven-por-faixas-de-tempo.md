---
layout: post
title: "Sistema Dial-A-Combo Data-Driven sem LSR (Janelas de Tempo na ROM)"
date: 2026-10-31
categories: snes 65816
---

Ao implementar uma sequência de ataques melee de 4 hits (*Jab 1*, *Jab 2*, *Cruzado* e *Finalizador*), a primeira abordagem utilizava deslocamento de bits (`lsr`) para dividir o timer do golpe e calcular os frames visuais. Embora funcional, essa abordagem acoplava a velocidade da animação a potências de 2 e ainda gerava risco de estouro do índice de sprites caso a duração total do timer fosse aumentada arbitrariamente na ROM.

No SNES, o loop principal roda a 60Hz, mas ações únicas como golpes precisam de temporização própria isolada do `FrameCounter` global, dividindo o golpe em Preparação, Impacto Ativo (Hitbox ligada) e Recuperação. Em vez de gastar ciclos calculando frações do timer, o hardware 65816 executa comparações imediatas (`cmp`) com altíssima velocidade contra bytes pré-definidos na tabela da ROM (`Combo_Data_Table`).

```65816
        ; Chaveamento visual e de hitbox via faixas de tempo na ROM (6 bytes/hit)
        lda a:WeaponStruct::Melee_Timer, y
        cmp Combo_Data_Table + 1, x     ; Corte 1: Preparação
        bcs SetFrame0
        cmp Combo_Data_Table + 2, x     ; Corte 2: Impacto Ativo
        bcs SetFrame1
SetFrame2:                              ; Restante: Recuperação
        lda #2
        sta a:WeaponStruct::Melee_Frame, y
```

Expandimos a `Combo_Data_Table` para 6 bytes por hit (Duração Total, Corte 1, Corte 2, Largura da Hitbox, Hitstun e Knockback) e desmembramos a rotina de combos (`UpdateMeleeCombo`) da física de projéteis (`UpdateProjectiles`). Assim, cada estágio do combo controla de forma independente o tempo de retenção de cada frame visual, a janela exata de ativação da hitbox e a reação progressiva de empurrão no inimigo.

**Regra de ouro:** Para animações síncronas com início, meio e fim cravados, substitua divisões por bitshift por limiares de comparação (`cmp`) lidos diretamente de tabelas data-driven na ROM.