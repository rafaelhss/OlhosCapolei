---
layout: post
title: "Migração de Screen-Space (8-bit) para World-Space (16-bit) e Câmera Bidirecional"
date: 2026-11-13
categories: snes 65816
---

Originalmente, o jogo operava em espaço de tela (Screen-Space de 8 bits), onde o deslocamento horizontal do herói apenas empurrava o cenário para a esquerda (`ScrollWorldLeft`), esmagando inimigos na borda e destruindo armas deixadas para trás. Para permitir que o jogador avançasse e recuasse livremente por uma fase longa (`LEVEL_WIDTH = 1024`) mantendo itens persistentes no chão, foi necessário migrar as coordenadas horizontais de todas as entidades para o espaço absoluto do mundo em 16 bits.

A OAM do Super Nintendo aceita apenas coordenadas X de 8 bits (0 a 255) para renderizar sprites na tela. Ao expandir `X_Pos`, hitboxes e hurtboxes para `.word` (16 bits) nas structs (`BigHeroStruct`, `MeleeCrabStruct`, `WeaponStruct` e `BulletStruct`), o movimento das entidades passou a ocorrer no mundo absoluto, exigindo uma etapa de conversão (`Screen_X = World_X - Camera_X`) e recorte de câmera (Culling) antes da gravação na `OAMMIRROR` para evitar que entidades fora da tela aparecessem como fantasmas devido ao truncamento do byte alto.

```65816
; Conversão World-Space (16-bit) para Screen-Space com Culling
rep #$20
.a16
lda a:WeaponStruct::X_Pos, y
sec
sbc Camera_X
sta z:DP_TEMP_02                ; Salva Screen_X com sinal
cmp #$FFC0                      ; >= -64 pixels (borda esquerda)?
bcs @IsVisible
cmp #256                        ; < 256 pixels (borda direita)?
bcc @IsVisible
sep #$20
.a8
rts                             ; Fora da câmera: ignora desenho, mantém na WRAM
```

Implementamos a rotina `UpdateCamera`, que centraliza `Camera_X` subtraindo 112 pixels da posição 16-bit do herói e aplica limites (clamping) entre `0` e `LEVEL_WIDTH - 256`, mantendo o `NMIHandler` intacto para atualizar `BG1HOFS` e `BG2HOFS` em ambas as direções. Nas rotinas de renderização (`DrawBigHero`, `DrawMeleeCrab`, `DrawMeleeCrabHP` e `DrawDroppedWeapon`), substituímos a leitura direta de `X_Pos` pelo `Screen_X` calculado, eliminando a destruição de itens ao sair da tela.

Regra de ouro: separe a simulação física no mundo (16 bits) da projeção na tela (8 bits); itens e inimigos fora da câmera continuam existindo na WRAM e apenas deixam de ocupar slots na `OAMMIRROR` até retornarem ao campo de visão.