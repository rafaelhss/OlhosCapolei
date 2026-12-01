---
layout: post
title: "Metasprites de 16x16 vs manipulação de tamanho 32x32 na High OAM do SNES"
date: 2026-10-30
categories: snes 65816
---

Ao configurar a `WeaponC` como um martelo maior, avaliamos usar o tamanho grande nativo de 32x32 já configurado no registrador `OBJSEL` ($2101) em vez de compor o objeto com múltiplos blocos de 16x16.

No hardware do SNES, apenas configurar `OBJSEL` não basta: o bit que alterna entre o tamanho pequeno (16x16) e grande (32x32) de cada sprite fica empacotado na tabela extra de 32 bytes no final da OAM (`OAMMIRROR + $0200`), onde cada byte controla 4 sprites simultaneamente. Além disso, sprites nativos de 32x32 exigem blocos quadrados rígidos na VRAM, desperdiçando espaço com pixels transparentes em armas alongadas e forçando ajustes separados nos offsets de colisão e chão.

```65816
; Exemplo de composição via tabela de Metasprite (blocos de 16x16)
WeaponC_Layout_Hammer:
    .byte 0,  0, $A4, $30           ; Bloco superior (16x16)
    .byte 0, 16, $C4, $30           ; Bloco inferior (16x16)
```