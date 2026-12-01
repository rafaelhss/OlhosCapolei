---
layout: post
title: "Prevenindo Erros de Redefinição de Símbolos no ca65 Eliminando Labels com @"
date: 2026-11-01
categories: snes 65816
---

À medida que as rotinas de renderização (`DrawBigHero`), movimentação (`MoveBigHero`) e colisão (`ApplyDamageToHero`) cresceram em complexidade, o assembler `ca65` começou a apresentar erros frequentes de redefinição de símbolos (*Symbol already defined*) e estouro de alcance em desvios relativos.

O uso do caractere `@` para labels locais baratas (como `@Exit` ou `@Start`) e de desvios anônimos (`+` e `-`) perdia o escopo adequado quando os blocos lógicos ficavam extensos, fazendo com que o montador confundisse referências entre sub-blocos distintos.

```65816
; Substituição de labels @ e desvios anônimos por nomes explícitos
DrawHero_StartDraw:
    ldy #$0000
DrawHero_Loop:
    ; ... lógica de OAM ...
    cpy #32
    bne DrawHero_Loop
    rts
```

Refatoramos todos os arquivos `.s` removendo completamente o prefixo `@` e os desvios anônimos, substituindo-os por labels descritivas prefixadas com o nome do procedimento (como `Hero_AttackAbort` e `MeleeCombo_Finished`) e organizando os blocos por proximidade física para permitir saltos curtos (`bra`, `bne`, `beq`).

Regra de ouro: evite labels com `@` e saltos anônimos no `ca65`; utilize nomes explícitos baseados no escopo da rotina para garantir auditoria limpa e evitar conflitos de montagem.