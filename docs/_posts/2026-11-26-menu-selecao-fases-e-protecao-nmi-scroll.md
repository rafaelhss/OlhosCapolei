---
layout: post
title: "Menu de Seleção de Fases, Paleta Dinâmica e Proteção de NMI no Scroll"
date: 2026-11-26
categories: snes 65816
---

Para permitir escolher entre a Fase 1 (dia) e uma Fase 2 de teste com céu anoitecido, implementamos uma máquina de estados global (`Game_State`) antes do loop de gameplay. Durante a transição do menu para a fase, o tilemap da rua aparecia desalinhado horizontalmente no primeiro frame.

Se o NMI disparar enquanto a tela está sendo recarregada ou se os registradores *write-twice* de scroll do PPU (`BG1HOFS`, `BG1VOFS`, `BG2HOFS`, `BG2VOFS`) não forem zerados antes de ligar a tela, o hardware exibe offsets residuais ou parciais. Além disso, a leitura dos botões `UP` (`$08`), `DOWN` (`$04`) e `START` (`$10`) no byte alto `JOYTRIGGER1 + 1` em 8-bit evita erros de faixa de constantes 16-bit.

```65816
; Proteção na carga da fase e zeramento dos scrolls write-twice:
stz NMITIMEN
lda #$8F
sta INIDISP
; ... carrega VRAM/CGRAM e zera BG1HOFS/VOFS e BG2HOFS/VOFS ...
lda #$81
sta NMITIMEN
```

Criamos `InitMenuScreen` e `UpdateMenu` usando sprites OAM como cursor seletor, uma tabela `Stage_Scripts_Table` indexada por `Current_Stage` e a sobrescrita da cor `\$00` da CGRAM (`Stage2_Sky_Color`) no `initBG` para simular o anoitecer na Fase 2, protegendo a transição com o desligamento temporário do NMI e o zeramento dos registradores de scroll.