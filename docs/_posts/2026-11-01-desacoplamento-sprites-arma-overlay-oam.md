---
layout: post
title: "Desacoplamento de Sprites de Arma com Renderização Overlay na OAM"
date: 2026-11-01
categories: snes 65816
---

Ao estruturar os layouts de animação OAM para os 4 golpes do combo da arma `Wood`, inicialmente acoplamos os blocos de tiles da madeira diretamente dentro das matrizes de sprite do protagonista em `BigHero.s`, o que misturava responsabilidades e inflava o banco gráfico do personagem.

Manter gráficos de armas específicos embutidos nas estruturas de renderização do herói gera forte acoplamento e desperdício de espaço na ROM, além de exigir layouts duplicados de 64 bytes para cada variação de item equipado.

```65816
; No GameLoop (Main.s): Renderização em duas etapas isoladas
jsr DrawBigHero                 ; Desenha apenas o corpo base do herói

lda BigHero + BigHeroStruct::Current_Weapon_ID
cmp #WEAPON_ID_WOOD
bne SkipMeleeOverlay

jsr LoadActiveWeaponToY         ; Carrega o slot da Wood em Y
jsr DrawMeleeWeaponOverlay      ; Desenha os 4 blocos da madeira por cima
```

Reorganizamos a arquitetura mantendo todos os layouts e vetores de animação da madeira estritamente dentro de `Weapon.s` (`Wood_Animation_Table`). Criamos a rotina `DrawMeleeWeaponOverlay`, que lê o `Melee_Frame` ativo da struct da arma, calcula o espelhamento horizontal (`H-Flip` via hardware com `eor #\$40`) baseado no `Facing` do herói e escreve apenas os 4 blocos da arma no `OAMMIRROR` logo após o corpo do personagem ser desenhado.

Regra de ouro: Cada subsistema deve ser o único dono de seus próprios dados gráficos; use renderização em camadas (overlay) na OAM em vez de fundir tiles de armas nos layouts do personagem.