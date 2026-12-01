---
layout: post
title: "Resolvendo Range Error com Números Negativos em 8-bit no Montador ca65"
date: 2026-10-29
categories: snes 65816
---

Durante a implementação da física de parábola 2D para os itens arremessáveis, o montador `ca65` interrompeu a compilação exibindo `Error: Range error (-3 not in [0..255])` e `Range error (-4 not in [0..255])` ao tentar carregar velocidades negativas imediatas no acumulador de 8 bits.

Com o acumulador travado em modo de 8 bits (`.a8`), o `ca65` valida valores literais imediatos como inteiros sem sinal no intervalo de `0` a `255`. Embora a CPU 65816 opere aritmética assinada utilizando complemento de dois (onde `-3` equivale a `$FD` e `-4` equivale a `$FC`), o montador exige que o programador explicite o truncamento para o byte inferior ao lidar com sinais negativos.

```65816
@ArremessoEsquerda:
        lda #<-3                ; Força truncamento para 8 bits assinados ($FD)
        sta Projectile_Pool + ProjectileEntity::Speed_X, x
@ConfigurarGravidade:
        lda #<-4                ; Impulso vertical inicial para cima ($FC)
        sta Projectile_Pool + ProjectileEntity::Speed_Y, x
```

Substituímos as constantes negativas diretas utilizando o operador de byte baixo `<` (escrevendo `#<-3` e `#<-4`) nas atribuições de `Speed_X` e `Speed_Y` dentro de `SpawnThrowable`.

Sempre utilize o operador `<` antes de valores imediatos negativos em modo `.a8` no `ca65` para converter o literal corretamente para complemento de dois de 8 bits.