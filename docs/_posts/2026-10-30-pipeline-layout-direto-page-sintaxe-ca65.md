---
layout: post
title: "Pipeline de animação via Direct Page e regras de sintaxe no montador ca65"
date: 2026-10-30
categories: snes 65816
---

Ao adicionar o estado de dano (`HurtTimer`) no `VaderCrab`, o ricochete físico da pedra funcionava, mas o inimigo não trocava os tiles da cabeça para a expressão de dano. Além disso, ao tentar compactar rótulos e instruções na mesma linha, o montador `ca65` acusou erros de `Unexpected trailing garbage characters` e `Symbol undefined`.

A falha visual ocorria porque o loop de desenho buscava o `Tile_ID` da tabela de dano, mas continuava lendo os atributos da tabela base fixa, além de sofrer interferência dos estados normais da IA. Já os erros de compilação foram causados por particularidades do parser do `ca65`, que não aceita múltiplas instruções separadas por dois-pontos na mesma linha e pode falhar no reconhecimento de rótulos locais se houver comentários mal formatados colados a eles.

```65816
; Seleção hierárquica de ponteiro na Direct Page (16-bit)
lda VaderCrab + VaderCrabStruct::HurtTimer
beq @CheckStates
ldy #.loword(VaderCrab_Layout_Hurt)
sty z:DP_WEAPON_POOL_PTR
bra @StartDraw

; Leitura unificada no loop de OAM
lda (DP_WEAPON_POOL_PTR),y          ; Lê X, Y, Tile e Atributos da mesma tabela
```

Unificamos a renderização armazenando o endereço base da matriz de animação ativa em um ponteiro de 16 bits na Direct Page (`sty z:DP_WEAPON_POOL_PTR`), fazendo o loop ler coordenadas, tiles e atributos da mesma fonte via endereçamento indireto indexado `(DP),y`. Também isolamos cada rótulo local e instrução em sua própria linha.