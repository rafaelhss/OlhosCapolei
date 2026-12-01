---
layout: post
title: "Estruturando o loop básico para mover um Sprite na tela"
date: 2026-12-01
categories: snes 65816
---

Para criar uma primeira ROM capaz de mover um objeto na tela com o controle, analisamos o fluxo fundamental que evita glitches gráficos durante a movimentação. Atualizar a posição de um sprite no meio da renderização do frame compromete o desenho na tela.

Na arquitetura do SNES, os sprites utilizam gráficos de 4bpp (16 cores) e seus atributos — como coordenadas X e Y e a escolha de uma das 8 sub-paletas na segunda metade da CGRAM — ficam armazenados na OAM (Object Attribute Memory). Para que a PPU desenhe o quadro sem falhas, a atualização da OAM precisa estar sincronizada com o período de V-Blank (o momento em que a TV termina de desenhar o frame atual).

Na prática, o loop principal do programa deve executar três etapas contínuas: ler o estado atual dos botões do controle, atualizar as variáveis de posição X e Y conforme a direção pressionada e aguardar o V-Blank para só então enviar as novas coordenadas para a OAM.