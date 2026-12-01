---
layout: post
title: "Restaurando o Efeito de Piscar (Flicker) no Hit Stun via Bitwise AND"
date: 2026-11-08
categories: snes 65816
---

Após a refatoração do pipeline gráfico em `DrawVaderCrab`, o inimigo parou de piscar quando recebia um golpe do jogador, permanecendo visível de forma estática durante todo o tempo de atordoamento (`HurtTimer`).

No SNES, o efeito clássico de piscar ao sofrer dano é obtido alternando a renderização dos sprites na OAM a cada quadro, sem precisar manipular paletas de cores. Como `HurtTimer` é decrementado em 1 unidade por frame durante o stun, seu bit menos significativo (bit 0) alterna naturalmente entre `0` (frames pares) e `1` (frames ímpares).

```65816
        lda a:VaderCrabStruct::HurtTimer, y
beq @IniciaDesenho              ; Se não estiver em stun, desenha normal
and #%00000001                  ; Testa o bit 0 (par vs ímpar)
beq @AbortaDesenho              ; Pula a escrita na OAM nos frames pares

```

Adicionamos um filtro logo no início de `DrawVaderCrab` que verifica `HurtTimer` com a máscara `and #%00000001`. Quando o resultado é zero, a rotina salta direto para o retorno (`@AbortaDesenho`), omitindo os sprites naquele frame e restaurando o efeito visual de piscar com custo mínimo de CPU.