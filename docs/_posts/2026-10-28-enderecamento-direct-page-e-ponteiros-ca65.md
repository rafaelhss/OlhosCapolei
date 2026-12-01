---
layout: post
title: "Prefixo z: e Ponteiros Indiretos na Direct Page no ca65"
date: 2026-10-28
categories: snes 65816
---

Ao tentar salvar o estado de dano do herói em uma constante da Direct Page (`sta DP_HURT_TILE`) para ler logo depois na montagem da OAM, o valor lido sempre retornava zero. Em outro momento, ao tentar ler tabelas de animação por ponteiro usando `sbc (z:DP_LAYOUT_PTR), Y`, o assembler `ca65` acusou erro de sintaxe.

Como o projeto não possui um segmento `ZEROPAGE` mapeado diretamente no arquivo de linker, o `ca65` pode interpretar símbolos numéricos de 1 byte como endereços absolutos de 16 bits (`$0001`), fazendo a escrita e a leitura acessarem locais diferentes da RAM. Já nos modos indiretos pós-indexados `(ponteiro), y`, o montador exige que o ponteiro esteja sem o prefixo `z:` interno, pois a sintaxe com parênteses já implica endereçamento na Direct Page.

```65816
; Escrita e leitura direta forçando 8 bits na Direct Page
sta z:DP_HURT_TILE
lda z:DP_HURT_TILE

; Leitura indireta pós-indexada válida no ca65
sbc (DP_LAYOUT_PTR),y
```

Resolvemos o problema adicionando o prefixo `z:` explicitamente nas instruções diretas (`sta z:DP_HURT_TILE`) para forçar opcodes de 8 bits, e removendo o prefixo de dentro dos parênteses nas leituras por ponteiro (`(DP_LAYOUT_PTR),y`), além de usar `#` para carregar valores literais de tiles.

Regra de ouro: sem segmento ZEROPAGE nativo no `ca65`, sempre use `z:` para acessos diretos de 8 bits e mantenha ponteiros indiretos limpos entre parênteses.