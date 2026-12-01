---
layout: post
title: "Organização de Tabelas em RODATA, Endereçamento Longo e Escopo .proc no ca65"
date: 2026-11-26
categories: snes 65816
---

Durante a criação das rotinas de salto parabólico e inicialização de pre-spawn (`SetupPreSpawnMeleeStats`, `UpdatePreSpawnState` e `UpdateSpawningState`), surgiram duas questões de organização e segurança no assembler `ca65`: declarar sub-rotinas como labels simples e manter tabelas constantes (`Spawn_Jump_Arc`) misturadas no segmento `CODE`.

No SNES e no `ca65`, deixar tabelas de dados dentro do segmento `CODE` arrisca a execução acidental de bytes de dados caso ocorra falha de fluxo, enquanto ler tabelas de `RODATA` com endereçamento absoluto de 16 bits falha se o Data Bank Register (`DBR`) estiver apontando para a WRAM (`$7E`) ou se o segmento estiver em outro banco de ROM. Além disso, labels simples não isolam o escopo de labels locais (`@`), gerando risco de colisão de nomes entre rotinas.

```65816
.proc UpdateSpawningState
    ; Leitura segura de tabela em RODATA usando endereçamento longo (24 bits)
    lda MeleeCrabStruct::Base_Ground_Y
    sec
    sbc f:Spawn_Jump_Arc, x
    sta MeleeCrabStruct::Y_Pos
    rts
.endproc
```

Movemos `Spawn_Jump_Arc` para o segmento `.segment "RODATA"`, forçamos a leitura com o prefixo de endereçamento longo de 24 bits (`f:Spawn_Jump_Arc, x`) para garantir o acesso independente do banco atual do `DBR`, e encapsulamos todas as sub-rotinas com `.proc` e `.endproc`.

Sempre isole rotinas em blocos `.proc`/`.endproc` no `ca65` para conter labels locais e utilize endereçamento longo (`f:`) ao acessar tabelas constantes em `RODATA` quando o `DBR` estiver apontando para a WRAM.