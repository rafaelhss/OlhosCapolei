---
layout: post
title: "Hierarquia de Sprites na OAM do SNES e Correção de Sprites Fantasmas"
date: 2026-11-04
categories: snes 65816
---

Durante o desenvolvimento do sistema de inventário, as armas coletadas pelo herói permaneciam renderizando atrás do corpo do personagem, mesmo quando manipulávamos os bits de prioridade nos atributos do sprite. Ao tentar inverter a ordem de execução das rotinas de desenho na `Main.s` condicionalmente, surgiu um efeito de "carimbo": uma cópia estática do herói ficava congelada na tela no ponto em que a arma era descartada.

Na arquitetura da PPU do SNES, os bits de prioridade da OAM (Bits 4 e 5) controlam apenas a sobreposição entre sprites e camadas de cenário (Backgrounds). Quando dois sprites se sobrepõem na mesma camada, o desempate visual é decidido estritamente pelo seu índice físico na tabela OAM (menor Sprite Index vence e fica na frente). Além disso, ao alternar dinamicamente a ordem de desenho sem limpar o buffer `OAMMIRROR`, os slots antigos ocupados pelo herói no frame anterior permaneciam com coordenadas válidas na memória de vídeo, gerando o sprite fantasma.

```65816
        ; 1. Desenha as armas primeiro (índices OAM menores -> ficam na frente)
        jsr DrawDroppedWeapon
        ; 2. Desenha o herói depois
        jsr DrawBigHero

@LimpezaFantasmas:
        cpx #512                        ; Fim da tabela de 128 sprites?
        bcs @TerminouLimpeza
        inx                             ; Pula X
        lda #$E0                        ; Esconde sprites remanescentes fora da tela
        sta OAMMIRROR, x
        inx
        inx
        inx
        bra @LimpezaFantasmas
```

Fixamos uma ordem linear no loop principal desenhando o pool de armas antes do herói, garantindo índices menores na OAM para os equipamentos. Para eliminar o efeito carimbo, adicionamos uma varredura no final do pipeline de renderização que preenche a coordenada Y de todos os slots não utilizados da `OAMMIRROR` até o byte 512 com `$E0`, ocultando-os fora da área visível.

Regra de ouro: no SNES, a ordem de chamada das rotinas de desenho define o Sprite Index e a profundidade entre sprites; sempre higienize o restante da tabela OAM com `Y = $E0` caso o número de sprites ativos varie entre frames.