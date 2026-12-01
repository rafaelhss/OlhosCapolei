---
layout: post
title: "Conversão de Coordenadas World para Screen no Debug da OAM"
date: 2026-12-01
categories: snes 65816
---

Ao implementar os marcadores visuais de debug na `OAMMIRROR` para visualizar as *hitboxes* das armas (`DrawWeaponHitboxDebug`) e as *hurtboxes* dos inimigos (`DrawHurtboxDebug`), os sprites indicadores deslizavam e aceleravam incorretamente pela tela sempre que o personagem caminhava para a direita na fase.

A causa raiz estava no cálculo de transformação entre espaço de mundo (*World Space*) e espaço de tela (*Screen Space*). Como `Hitbox_X1`, `Hitbox_X2`, `Hurtbox_X1`, `Hurtbox_X2` e `Camera_X` são variáveis de 16 bits (`word`) já posicionadas nas coordenadas globais do mapa, somar `Camera_X` (`clc` / `adc Camera_X`) duplicava o deslocamento da câmera no sprite de debug. Além disso, como a tabela principal da OAM armazena apenas 8 bits para a coordenada X, valores fora do intervalo visível `0..255` sofriam *wrap-around* e reapareciam na tela como sprites fantasmas.

```65816
    rep #$20
    .a16
    lda weapon_addr + WeaponStruct::Hitbox_X1
    sec
    sbc Camera_X            ; Subtrai Camera_X para obter Screen_X
    sta z:DP_TEMP_00
    and #$FF00              ; Verifica se saiu da faixa visível 0..255
    bne @SkipSprite         ; Ignora o desenho se estiver fora da tela

    sep #$20
    .a8
    lda z:DP_TEMP_00
    sta a:OAMMIRROR, X
```

Substituímos a adição pela subtração em 16 bits (`sec` / `sbc Camera_X`) usando `rep #$20` e `sep #$20` para alternar o tamanho do acumulador. Também adicionamos uma verificação com `and #$FF00` para descartar pontos fora dos limites da tela e filtros de estado (`Hitbox_Active` nas armas e `STATE_DEAD` nos inimigos) para exibir os marcadores apenas quando ativos.

Regra de ouro: para converter coordenadas absolutas do mundo para a tela da OAM no 65816, subtraia sempre a posição da câmera em modo 16 bits antes de truncar o resultado para 8 bits.