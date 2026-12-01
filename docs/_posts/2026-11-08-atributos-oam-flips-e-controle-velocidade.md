---
layout: post
title: "Atributos de Flip da OAM, RNG com Máscara e Controle Sub-Pixel"
date: 2026-11-08
categories: snes 65816
---

Para refinar o comportamento e o visual dos inimigos, precisávamos espelhar sprites via hardware, sortear tempos de descanso em faixas específicas sem divisões custosas e reduzir a velocidade de perseguição abaixo do mínimo nativo de 1 pixel por frame.

No byte de atributos da OAM do SNES, os espelhamentos são controlados pelos bits 6 (`$40` para Horizontal Flip) e 7 (`$80` para Vertical Flip). Para evitar divisões lentas no sorteio de números, utilizamos máscaras de bits (`and`) combinadas com rejeição de teto. Já para desacelerar os inimigos além de 1px/frame, aplicamos o filtro de execução alternada baseado no contador global de frames (`FrameCounter`).