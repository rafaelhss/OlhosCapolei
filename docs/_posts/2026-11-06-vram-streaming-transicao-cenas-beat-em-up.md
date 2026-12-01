---
layout: post
title: "VRAM Streaming e Troca Dinâmica de Assets em Beat 'em Ups"
date: 2026-11-06
categories: snes 65816
---

Ao projetar fases complexas de um beat 'em up, identificamos a necessidade de mudar drasticamente o ambiente e os inimigos dentro de uma mesma fase (como sair de uma rua e entrar em um bar) sem que os gráficos novos colidissem ou excedessem o limite de 64 KB da VRAM.

Como a VRAM não comporta todos os tiles de cenário e todos os tipos de inimigos de uma fase inteira simultaneamente, manter os assets estáticos limitaria a progressão visual. No entanto, a mecânica clássica de beat 'em up — onde a câmera trava em ondas de combate ("GO") e depois avança por scrolling ou transições de porta/elevador — cria janelas de tempo ideais para atualizar a memória de vídeo durante o V-Blank.

A solução estruturada foi o uso de VRAM Streaming (Dynamic VRAM Loading) aliado à gestão inteligente de paletas. Durante o scrolling ou cortes de transição entre cenas, o motor usa DMA no V-Blank para sobrescrever os tiles de cenário antigos e substituir os gráficos da onda anterior de inimigos em um buffer de sprites dedicado (mantendo o protagonista e itens universais, como caixas e comidas, fixos na VRAM). Para multiplicar a variedade sem custo de memória, aplicamos Palette Swap para criar variações de cor dos mesmos inimigos e alterar a iluminação de cenários reaproveitando os mesmos tiles.

Regra de ouro: Utilize as travas de câmera, transições de sala e o V-Blank para fazer carga sob demanda via DMA na VRAM, reservando espaço fixo apenas para o protagonista e objetos recorrentes da fase.