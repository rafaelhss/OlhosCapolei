---
layout: post
title: "Estratégia Híbrida de Background e Meta-sprites para Chefes Gigantes no SNES"
date: 2026-10-20
categories: snes 65816
---

Renderizar chefes de tela inteira mantendo o console configurado no par de sprites 8x8 e 16x16 representa um desafio de engenharia, pois montar uma figura massiva apenas com blocos pequenos estouraria rapidamente os limites de sprites por scanline e de memória OAM.

Na arquitetura do SNES (especificamente no Modo 1, que oferece três camadas de fundo), as camadas de Background (BG) são processadas separadamente dos sprites e não sofrem com o limite de 340 pixels por linha horizontal nem consomem os 128 slots da OAM. Além disso, o hardware permite movimentar camadas de fundo inteiras via scroll e espelhar tiles de sprites horizontalmente sem duplicar gráficos na VRAM.

A solução consolidada, exemplificada pela batalha final contra o Bowser em *Super Mario World*, divide o chefe em duas camadas: a base massiva e de movimento contínuo (o carro voador) é desenhada em uma camada de fundo dedicada (BG2) movida por scroll de hardware, enquanto apenas as partes articuladas superiores são montadas como um mosaico de 6 a 8 meta-sprites de 16x16, reaproveitando tiles espelhados para economizar VRAM e evitar *flicker*.