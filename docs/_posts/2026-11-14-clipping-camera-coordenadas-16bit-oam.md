---
layout: post
title: "Conversão de Coordenadas Globais 16-Bit para Tela e Clipping na OAM"
date: 2026-11-14
categories: snes 65816
---

Quando o personagem avançava pelo cenário além dos primeiros 256 pixels, os ícones de HP dos inimigos (`DrawMeleeCrabHP`), as armas caídas no chão (`DrawDroppedWeapon`) e os projéteis (`DrawBullet`) reapareciam do lado oposto da tela ou deslizavam presos à câmera em vez de permanecerem fixos no mapa.

Como o hardware de sprites do SNES (OAM) trabalha com coordenadas horizontais visíveis de `0` a `255` (mais o 9º bit na tabela extra), gravar diretamente o byte baixo de uma posição global de 16 bits sem subtrair `Camera_X` faz o sprite ignorar o scroll. Além disso, quando `X_Pos - Camera_X` resulta em valor negativo (`$FFxx`) ou maior que `255` (`$01xx`), o byte baixo sofre *wrap-around* e desenha o objeto na borda oposta da tela.

```65816
        rep #$20
        .a16
        lda a:WeaponStruct::X_Pos, y
        sec
        sbc Camera_X            ; Converte posição global para posição de tela
        sta z:DP_TEMP_00

        and #$FF00              ; Testa se está fora da faixa 0..255
        beq @InScreen
        sep #$20
        .a8
        rts                     ; Descarta o sprite antes de gravar na OAM
```

Aplicamos essa conversão `Screen_X = X_Pos - Camera_X` em 16 bits seguida do filtro `and #$FF00` em `DrawMeleeCrabHP`, `DrawDroppedWeapon`, `DrawBullet` e `DrawBullet2`, além de atualizar `TriggerHeroDamageEffect` e `UpdateProjectiles` para calcular os limites laterais relativos a `Camera_X`.