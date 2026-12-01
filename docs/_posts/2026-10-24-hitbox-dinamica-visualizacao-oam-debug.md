---
layout: post
title: "Calculando Hitbox Dinâmica e Depurando Sprites na OAM"
date: 2026-10-24
categories: snes 65816
---

Ao implementar o golpe do `VaderCrab`, precisávamos projetar a caixa de colisão (`Hitbox_X1`, `X2`, `Y1`, `Y2`) conforme o lado para onde ele olhava (`Facing`) e renderizar quadrados de debug na tela via `OAMMIRROR`. Durante os testes, os sprites de debug não apareciam na tela e depois pareciam ignorar alterações de paleta e banco gráfico.

Identificamos três causas na arquitetura do código: a falta do prefixo `a:` em `sta a:OAMMIRROR, X` fazia o `ca65` truncar o índice `X` de 16 bits (`.i16`); a ausência do símbolo `#` em `lda $01` lia o endereço `$01` da RAM em vez do valor imediato; e o tamanho de sprites 16x16 na PPU alterava a paginação da VRAM ao alternar o bit 0 do atributo OAM, exigindo usar tiles no fim da tabela principal (como `$FE`).

```65816
    ; Exemplo de escrita segura na OAM para debug da Hitbox
    lda VaderCrab + VaderCrabStruct::Hitbox_X1
    sta a:OAMMIRROR, X      ; Prefixo 'a:' preserva o índice X de 16 bits
    inx
    lda VaderCrab + VaderCrabStruct::Hitbox_Y1
    sta a:OAMMIRROR, X
    inx
    lda #$FE                ; Tile sólido no final da Tela 0
    sta a:OAMMIRROR, X
    inx
    lda #$30                ; '#' obrigatório para valor imediato (Prioridade 3)
    sta a:OAMMIRROR, X
    inx
```

Calculamos a projeção da garra apenas durante o frame ativo do ataque (`Attacking_Anim_Frame == 1`), somando ou subtraindo deslocamentos em relação ao `X_Pos` conforme o `Facing`. Na rotina `DrawVaderHitboxDebug`, corrigimos a ordem `LDA` antes de `STA`, adicionamos o `#` nos literais e forçamos `a:OAMMIRROR, X` para renderizar os blocos de debug corretamente.

Sempre verifique o prefixo `#` em valores imediatos e force o endereçamento absoluto (`a:`) ao indexar buffers na WRAM com registradores de 16 bits no `ca65`.