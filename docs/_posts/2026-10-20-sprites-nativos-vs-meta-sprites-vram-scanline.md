---
layout: post
title: "Trade-off entre Sprites Nativos Grandes e Meta-sprites na VRAM e Scanline"
date: 2026-10-20
categories: snes 65816
---

Ao projetar personagens grandes no SNES, surge a decisão arquitetural entre utilizar um único sprite nativo grande do hardware (como 32x32 ou 64x64) ou construir a entidade juntando múltiplos sprites menores (8x8 ou 16x16) através da técnica de meta-sprites.

Embora um único sprite nativo grande poupe ciclos da CPU (por exigir apenas um cálculo de coordenadas X/Y por frame) e consuma apenas 1 dos 128 slots da OAM, ele esbarra em dois gargalos severos do hardware. Primeiro, cada frame de 64x64 consome 2 KB dos 64 KB totais de VRAM compartilhados com cenários, tilemaps e paletas, desperdiçando espaço com áreas transparentes. Segundo, a PPU não ignora pixels transparentes durante a renderização de linha, contabilizando toda a largura da caixa no limite de scanline (máximo de 32 sprites ou 340 pixels teóricos por linha horizontal), o que facilita o surgimento de *flicker* quando combinados a tiros e itens.

A abordagem prática recomendada é adotar meta-sprites compostos por blocos menores (8x8 e 16x16) para personagens de formato irregular. Recortando apenas as áreas que contêm arte visível, economiza-se mais de 60% de VRAM e reduz-se o impacto na largura da scanline.