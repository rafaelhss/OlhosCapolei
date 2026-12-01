---
layout: post
title: "Resolvendo Range Errors de Desvios Condicionais no Assembler ca65"
date: 2026-10-24
categories: snes 65816
---

À medida que a máquina de estados do PennyCrab cresceu para comportar caminhada, preparação e ataque, o compilador passou a interromper o build com mensagens de `Range error (not in [-128..127])` nas instruções de desvio condicional (`bne`, `beq`).

Na arquitetura 65816, as instruções padrão de desvio condicional relativo (`bne`, `beq`, `bcc`, `bcs`) utilizam um deslocamento assinado de 8 bits, limitando o alcance do salto a no máximo 127 bytes para frente ou 128 bytes para trás. Quando o código intermediário ultrapassa esse tamanho, o salto falha na montagem.

```65816
; Uso de trampolim com salto absoluto (jmp) para contornar o limite de 127 bytes
lda PennyCrab + PennyCrabStruct::State
cmp #STATE_PREPARING
beq JumpToPrepare
bra WalkFrameUpdate

JumpToPrepare:
    jmp StatePrepare_Logic      ; Alcance de 64 KB (banco inteiro)
```

Para manter o código estável sem depender de desvios curtos frágeis, criamos pequenos rótulos intermediários ("trampolins") próximos à comparação original que executam instruções `jmp` absolutas para os blocos distantes, além de utilizarmos `brl` (Branch Relative Long) quando necessário dentro da mesma rotina.