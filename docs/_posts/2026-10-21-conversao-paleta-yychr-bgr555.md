---
layout: post
title: "Conversão de Paletas de 768 Bytes do YY-CHR para BGR555 no SNES"
date: 2026-10-21
categories: snes 65816
---

Durante o desenvolvimento do pipeline gráfico de OlhosCapolei, precisávamos manter o YY-CHR para desenhar os sprites visualmente, mas o arquivo `.pal` exportado por ele possuía 768 bytes, tornando-se inutilizável para importação direta via `.incbin` na ROM do SNES.

A causa raiz é que o YY-CHR exporta paletas no padrão VGA de PC (256 cores em RGB de 24 bits, totalizando 768 bytes), enquanto o hardware da CGRAM do SNES exige paletas de 16 cores compactadas no formato BGR555 Little Endian de 15 bits (2 bytes por cor, totalizando 32 bytes puros).

Criamos um script de build em Python (`convertey.py`) que lê apenas os primeiros 48 bytes (16 cores RGB888) do arquivo gerado pelo YY-CHR, descarta o restante, aplica shift de bits (`>> 3`) para converter cada canal de 8 para 5 bits, empacota no formato `0BBBBBGGGGGRRRRR` e grava um binário limpo de 32 bytes em Little Endian prontos para o `Assets.s`.

Regra de ouro: separe a ferramenta de desenho da geração de dados de hardware. Use editores visuais para criar os tiles e automatize o empacotamento de paletas com scripts para evitar lixo de memória na ROM.