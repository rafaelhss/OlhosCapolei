---
layout: post
title: "Prioridade OAM entre Sprites de Armas e Tiles de Background no SNES"
date: 2026-11-26
categories: snes 65816
---

Ao testar o jogo no hardware real do SNES, identificamos dois problemas visuais nas armas caídas no chão: o pedaço de pau aparecia desenhado por trás das janelas do cenário (BG), e sprites single-tile como a pedra e o martelo sumiam ou apareciam dependendo da direção para a qual o personagem olhava (esquerda ou direita).

No formato de atributos OAM do SNES (`vhoopppc`), os bits `oo` definem a prioridade do sprite (`0` a `3`). No Mode 1, tiles de background com o bit de alta prioridade ativo ficam na frente de sprites com prioridade OAM `0` ou `1`, exigindo que o sprite tenha prioridade `2` (`\$20`) ou `3` (`\$30`) para sobrepor o cenário. Além disso, no *Fast Path* de single-tile do `DrawDroppedWeapon`, o byte de atributos OAM estava sofrendo influência de bits residuais ou do estado de direção do jogador desenhado anteriormente, alternando a prioridade conforme o lado para onde o herói virava.

Diagnosticamos que a correção reside na montagem do byte de atributos OAM dentro de `DrawDroppedWeapon` (`Weapon2.s`), garantindo que os bits de prioridade (`\$20` ou `\$30`) estejam explicitamente definidos para todas as armas e isolados de valores residuais de registradores ou da orientação do jogador.

Sempre defina explicitamente os bits de prioridade no byte de atributos OAM de cada sprite para evitar que o background cubra objetos do chão ou que estados anteriores de registradores alterem a visibilidade.