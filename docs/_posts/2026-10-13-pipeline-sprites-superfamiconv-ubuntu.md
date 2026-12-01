---
layout: post
title: "Pipeline de conversão de Sprites com SuperFamiconv no Ubuntu"
date: 2026-10-13
categories: snes 65816
---

Durante a preparação de assets no Ubuntu, a conversão manual de sprites maiores que 8x8 pixels apresentou problemas de corte nos tiles, desalinhamento de blocos e paletas geradas completamente zeradas (pretas) ao utilizar imagens sem indexação estrita ou extensões não suportadas como BMP.

A versão atual do SuperFamiconv (reescrita em Rust) exige exclusivamente imagens PNG com assinatura válida e utiliza parâmetros específicos para impedir que a deduplicação padrão descarte blocos vazios ou altere a ordem sequencial esperada pelos sprites do SNES. Além disso, arquivos PNG salvos em True Color (RGB/RGBA) sem índice de transparência explícito fazem com que o conversor falhe ao mapear a tabela de cores BGR555, zerando a paleta para preto.

A solução consolidada no pipeline foi padronizar a imagem de entrada para PNG indexado de 16 cores (usando ImageMagick quando necessário) e executar o SuperFamiconv com as flags estritas de sprite e cor de transparência: `superfamiconv convert -M snes --bpp 4 --sprite-mode -i boy2.png -t boy2.bin -p boy2.pal --color-zero "#000000"`.

Regra de ouro: Sempre utilize PNGs limpos, force `--bpp 4 --sprite-mode` para manter a ordem sequencial dos blocos de 8x8 e declare `--color-zero` para garantir a extração correta da paleta BGR555 e do índice 0 transparente.