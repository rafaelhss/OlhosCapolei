---
layout: post
title: "Entendendo a CGRAM e o formato de cores BGR15 no SNES"
date: 2026-10-03
categories: snes 65816
---

Ao investigar como o Super Nintendo lida com cores, vimos que ele não utiliza valores RGB tradicionais de 24 bits. Toda a paleta ativa do console reside na CGRAM (Color Generator RAM), uma memória interna dedicada dentro da PPU com exatamente 512 bytes, capaz de armazenar até 256 cores simultâneas escolhidas a partir de uma paleta mestre de 32.768 tons.

A arquitetura organiza esses 512 bytes em 256 entradas de 2 bytes (16 bits) cada, onde apenas 15 bits codificam a cor real no formato BGR15 (5 bits para Azul, 5 para Verde e 5 para Vermelho, deixando o 16º bit sem uso). Logicamente, a tabela é dividida ao meio: os índices `0` a `127` atendem às camadas de fundo (Backgrounds), enquanto os índices `128` a `255` são reservados para os Sprites.

Na prática, nossos assets gráficos (em 2bpp, 4bpp ou 8bpp) armazenam apenas índices numéricos e precisam respeitar a regra de transparência do hardware: o índice `0` absoluto da CGRAM define a cor de fundo da TV (backdrop), enquanto o primeiro índice de cada sub-paleta individual é tratado automaticamente como transparente pela PPU.

Como regra de ouro: em paletas de 16 cores (4bpp), apenas 15 cores podem ser usadas para desenhar de fato, e cada cor precisa ser codificada na ordem de bytes `.BBBBBGG` (byte alto) e `GRRRRR..` (byte baixo).