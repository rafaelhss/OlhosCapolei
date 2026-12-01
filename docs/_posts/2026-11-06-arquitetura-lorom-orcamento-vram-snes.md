---
layout: post
title: "Arquitetura LoROM vs. Orçamento de VRAM no SNES"
date: 2026-11-06
categories: snes 65816
---

Durante o planejamento inicial do projeto em arquitetura LoROM, surgiu a dúvida sobre o espaço disponível para armazenar tiles e backgrounds e como isso limitaria a criação de fases longas ou a variedade de personagens. O desafio era entender se o tamanho do cartucho dita diretamente o limite visual de uma cena.

Na arquitetura do SNES, existe uma separação estrita entre o armazenamento na ROM (512 KB a 4 MB em LoROM, dividida em bancos de 64 KB com áreas úteis de 32 KB) e a memória de exibição. O console não lê gráficos diretamente do cartucho durante a renderização; tudo precisa passar pela VRAM, que possui apenas 64 KB totais. Esse espaço precisa ser fatiado entre Backgrounds (geralmente 32 KB a 48 KB), Sprites (8 KB a 16 KB) e Tilemaps, considerando que cada tile de 8x8 pixels consome 32 bytes em 4bpp ou 64 bytes em 8bpp.

Para viabilizar fases longas e muitos personagens sem estourar o hardware, a abordagem definida foi projetar o jogo em blocos modulares (biomas ou fases) e utilizar algoritmos de compressão de dados (como RLE ou LC_LZX) na ROM para armazenar milhares de tiles, carregando apenas o necessário para a tela atual via DMA. No Modo 1, conseguimos o melhor equilíbrio entre múltiplos planos de fundo (dois de 16 cores e um de 4 cores) e economia de VRAM.

Regra de ouro: A capacidade da LoROM limita o tamanho total da campanha e a variedade de assets do jogo inteiro, mas é o orçamento de 64 KB da VRAM que dita rigorosamente a variedade visual simultânea em uma mesma tela.