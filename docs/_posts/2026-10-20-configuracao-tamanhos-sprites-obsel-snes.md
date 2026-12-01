---
layout: post
title: "Configuração de Tamanhos de Sprites no Hardware do SNES ($2101 OBSEL)"
date: 2026-10-20
categories: snes 65816
---

No desenvolvimento para Super Nintendo (SNES), a definição das dimensões dos objetos na tela exige atenção à arquitetura rígida da unidade de processamento gráfico (PPU), que não permite misturar livremente tamanhos arbitrários de sprites durante uma mesma cena.

A causa raiz dessa restrição está no registrador OBSEL ($2101) e na estrutura da memória OAM. Para economizar memória interna e simplificar o chip gráfico, a PPU obriga o desenvolvedor a escolher um par fixo de dois tamanhos padrão (como 8x8 e 16x16, ou 32x32 e 64x64). Cada um dos 128 sprites suportados pelo console possui apenas um único bit de tamanho (*Size Bit*) na OAM: o valor 0 força o sprite a usar a dimensão menor configurada, enquanto o valor 1 aplica a dimensão maior.

A solução consolidada é configurar o par de tamanhos adequado no registrador OBSEL conforme a necessidade da fase — sendo a combinação 8x8 e 16x16 a mais adotada — e gerenciar o *Size Bit* individualmente para cada entidade na OAM, destinando o tamanho menor para projéteis ou itens e o maior para blocos de personagens.