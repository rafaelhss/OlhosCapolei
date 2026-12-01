---
layout: post
title: "Montando Personagens 16x32 e os Limites de Sprites do SNES"
date: 2026-10-16
categories: snes 65816
---

Durante a estruturação do herói principal, surgiu a dúvida entre configurar o registrador `OBSEL` (`$2101`) para trabalhar com o par de tamanhos 8x8 e 32x32 ou manter o padrão 8x8 e 16x16 empilhando dois blocos verticalmente para formar um personagem de 16x32 pixels.

O hardware do SNES restringe o jogo a apenas dois tamanhos globais predefinidos no `OBSEL`, selecionados pelo bit par na Tabela OAM Extra (`0` para pequeno, `1` para grande). Usar sprites de 32x32 para um personagem de 16x32 desperdiça metade dos 16 tiles de VRAM consumidos pelo bloco. Além disso, o SNES possui limites rígidos de hardware: no máximo 128 sprites globais na OAM e apenas 32 sprites ou 34 tiles (272 pixels) por linha horizontal (*scanline*), estourando facilmente e causando *flickering* ou cortes se blocos largos forem usados sem necessidade.

A abordagem consolidada foi manter a configuração em 8x8 e 16x16 e montar o herói de 16x32 combinando dois sprites de 16x16 posicionados com 16 pixels de diferença no eixo Y. Quando o bit de tamanho grande é ativado, a própria PPU agrupa automaticamente 4 tiles de 8x8 adjacentes da VRAM para formar cada bloco de 16x16.

**Regra de ouro:** Empilhar dois sprites de 16x16 para criar personagens de 16x32 economiza 100% do espaço da VRAM e consome apenas 2 slots da OAM e 2 tiles de largura por *scanline*.