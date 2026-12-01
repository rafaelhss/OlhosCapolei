---
layout: post
title: "Evitando underflow de bordas e loops infinitos de ricochete no SNES"
date: 2026-10-30
categories: snes 65816
---

Durante os testes de movimentação e arremesso, surgiram dois bugs físicos graves: o `BigHero` atravessava a borda esquerda e o teto da tela reaparecendo do lado oposto, e a pedra arremessada contra a parede direita ficava presa nela subindo infinitamente até dar underflow no eixo Y.

O primeiro bug ocorreu por underflow de 8 bits sem sinal: ao subtrair velocidade de uma posição `X_Pos` próxima de `$00`, o valor capotava para `$FD`/`$FF` (253–255), fazendo o teste `cmp #0` interpretar que o personagem estava na extrema direita. O segundo bug acontecia porque o ricochete invertia a velocidade horizontal (`Speed_X`), mas deixava `X_Pos` ainda dentro da zona de colisão da parede, fazendo o frame seguinte inverter a velocidade novamente e injetar impulso vertical (`Speed_Y = -4`) em loop eterno.

```65816
; Captura de underflow na esquerda usando janela de tolerância
lda BigHero + BigHeroStruct::X_Pos
cmp #240                            ; Se capotou de $00 para >= 240
bcc CheckHeroRight
lda #SCREEN_LEFT                    ; Satura na borda esquerda
sta BigHero + BigHeroStruct::X_Pos

; Descolando o projétil da parede direita antes de inverter Speed_X
lda #(SCREEN_RIGHT - 17)            ; Empurra 1px para fora da colisão
sta WeaponA + WeaponStruct::X_Pos
```

Corrigimos as bordas do herói criando uma barreira de saturação que intercepta valores capotados (`>= 240`) e os fixa em `SCREEN_LEFT`/`SCREEN_TOP`. Para a pedra, forçamos o reposicionamento de `X_Pos` para 1 pixel fora do limite da parede no exato frame do impacto antes de aplicar o complemento de dois (`eor #$FF` + `adc #1`) em `Speed_X`.

Sempre que inverter a velocidade de um objeto em uma colisão, garanta que sua coordenada seja empurrada para fora da área de interseção no mesmo frame.