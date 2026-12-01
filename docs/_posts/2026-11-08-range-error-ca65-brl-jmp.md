---
layout: post
title: "Resolvendo Range Error no Montador CA65 com Saltos Longos (BRL e JMP)"
date: 2026-11-08
categories: snes 65816
---

Após expandir a lógica de cerco e evasão dentro de `ApplyEnemyPhysics`, a compilação falhou no CA65 com mensagens de `Error: Range error (169 not in [-128..127])` apontando para os desvios internos da rotina.

As instruções de desvio relativo condicional (`BEQ`, `BNE`, `BCC`, `BCS`) e o desvio curto incondicional (`BRA`) utilizam um deslocamento assinado de 8 bits, limitando o salto a um alcance máximo de -128 a +127 bytes na ROM. O crescimento do código empurrou os rótulos de destino para além dessa janela.

```65816
        lda a:VaderCrabStruct::State, y
        cmp #STATE_WALKING
        beq @JumpFim1                   ; Desvio condicional curto para um trampolim
        lda #STATE_WALKING
        sta a:VaderCrabStruct::State, y
@JumpFim1:
        brl @CheckFimEixoX              ; Salto relativo longo de 16 bits
```

Substituímos os desvios curtos distantes pela instrução nativa de 16 bits do 65816 `BRL` (*Branch Relative Long*, que alcança até 32 KB) e criamos pequenos rótulos intermediários ("trampolins") para que os desvios condicionais curtos (`BEQ`) saltassem apenas poucos bytes até um `BRL` ou `JMP` longo.