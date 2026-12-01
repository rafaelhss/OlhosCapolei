---
layout: post
title: "Prioridade de Slot OAM vs Prioridade de Camada na Sobreposição de Sprites"
date: 2026-11-04
categories: snes 65816
---

Mesmo após configurar as armas equipadas com a prioridade máxima de sprite (`%11` / `$30`), os itens na mão do personagem continuavam sendo renderizados atrás do corpo do herói, quebrando a sobreposição necessária para um Beat 'em Up.

Na PPU do SNES, quando dois sprites compartilham exatamente a mesma prioridade de camada (neste caso, ambos utilizando Prioridade 3), o desempate visual é decidido pela ordem física dos dados dentro da tabela OAM. Sprites gravados nos primeiros índices da `OAMMIRROR` (offset `X` menor) possuem precedência visual absoluta sobre sprites gravados posteriormente. Como `DrawBigHero` era chamado antes de `DrawDroppedWeapon` em `Main.s`, o herói sempre ocupava os slots iniciais e cobria a arma.

```65816
        ; 4. SISTEMA DE RENDERIZAÇÃO FINAL
        ldx #$0000     
        jsr DrawVaderCrab

        ; Armas desenhadas primeiro ocupam slots menores na OAM
        ldy #.loword(WeaponA)            
        jsr DrawDroppedWeapon     

        ; Herói desenhado depois fica atrás na mesma prioridade
        jsr DrawBigHero          
```

Invertimos a ordem de execução no pipeline de renderização em `Main.s`, chamando `DrawDroppedWeapon` para o pool de armas antes de chamar `DrawBigHero`. Dessa forma, as armas passaram a preencher os primeiros slots da `OAMMIRROR`, garantindo a sobreposição correta sobre a mão do herói.

Regra de ouro: no SNES, a ordem de chamada das rotinas que preenchem o buffer da OAM define diretamente quem aparece na frente quando dois sprites dividem a mesma prioridade de camada.