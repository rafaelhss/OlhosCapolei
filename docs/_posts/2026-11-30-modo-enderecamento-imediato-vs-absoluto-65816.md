---
layout: post
title: "O perigo de esquecer o prefixo # no 65816: Modo Imediato vs. Zero Page"
date: 2026-11-30
categories: snes 65816
---

Ao implementar dois modos de movimento para os inimigos (`MOVE_MODE_GROUND = 0` e `MOVE_MODE_AIR = 1`), os inimigos continuavam sendo travados no limite vertical da rua (`STREET_TOP_Y`), ignorando completamente a configuração de voo definida na rotina de inicialização (`SetupDefaultMeleeStats`).

A causa raiz foi a ausência do caractere `#` na instrução de carga. Sem o prefixo `#`, o montador `ca65` interpreta `LDA MOVE_MODE_AIR` como endereçamento direto (Zero Page), fazendo a CPU ler o conteúdo do endereço `$0001` da RAM — que estava zerado — em vez de carregar o valor constante `#1`.

```65816
; ERRADO: Lê o byte armazenado no endereço $0001 da Zero Page (valor 0)
        lda MOVE_MODE_AIR
        sta a:MeleeCrabStruct::Movement_Mode, x

; CORRETO: Carrega o valor constante #1 (Modo Imediato)
        lda #MOVE_MODE_AIR
        sta a:MeleeCrabStruct::Movement_Mode, x
```

Adicionamos o prefixo `#` na atribuição do `Movement_Mode` em `Init.s` e garantimos a mesma inicialização em `SetupPreSpawnMeleeStats` para os inimigos gerados pelo `StageDirector`. Com o valor `#1` gravado corretamente na struct, a sub-rotina `ClampEnemyY` passou a distinguir inimigos terrestres de aéreos.

Regra de ouro no 65816: ao trabalhar com constantes numéricas, sempre verifique o `#`. Esquecê-lo não gera erro de compilação, mas transforma uma constante em uma leitura silenciosa de endereço de memória.