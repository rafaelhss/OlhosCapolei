---
layout: post
title: "Diferença estrutural entre Tiles e Tilemaps na VRAM do SNES"
date: 2026-10-13
categories: snes 65816
---

Ao iniciar a estruturação gráfica de um projeto para Super Nintendo, a separação entre os dados visuais brutos e a montagem de tela pode gerar confusão, já que o console não desenha bitmaps contínuos diretamente na tela.

Na arquitetura de vídeo do SNES, os gráficos são divididos em duas estruturas armazenadas separadamente na VRAM. Os Tiles (padrões) são blocos gráficos individuais de 8x8 pixels armazenados em profundidades de cor de 2bpp a 8bpp, funcionando apenas como texturas sem posição definida. Já o Tilemap é uma matriz de referências onde cada entrada ocupa 16 bits (2 bytes) e dita onde cada bloco será desenhado, armazenando o índice do tile, a paleta selecionada, o espelhamento (flip horizontal/vertical) e a prioridade de exibição.

A aplicação prática dessa arquitetura consiste em carregar os dados brutos de pixels apenas uma vez na VRAM e utilizar um tilemap (como uma grade básica de 32x32 tiles) para referenciar e repetir essas peças múltiplas vezes sem duplicar dados gráficos na memória.

Regra de ouro: Tiles guardam os pixels brutos (o desenho); Tilemaps guardam apenas as coordenadas e atributos de 16 bits (a planta baixa) para reaproveitar esses tiles na tela.