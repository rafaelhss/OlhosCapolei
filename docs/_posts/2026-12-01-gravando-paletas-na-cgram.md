---
layout: post
title: "Gravando cores na CGRAM com os registradores $2121 e $2122"
date: 2026-12-01
categories: snes 65816
---

Ao estudar como enviar paletas para o hardware, identificamos que a S-CPU não pode escrever na CGRAM a qualquer momento: fazer isso enquanto a tela desenha pixels ativamente gera erros visuais por escrita em endereços incorretos. O acesso seguro só ocorre durante o V-Blank, o H-Blank ou com a tela apagada via Force Blank.

A comunicação com a CGRAM passa por dois registradores mapeados: `$2121` (CGADD), que seleciona o índice de 0 a 255, e `$2122` (CGDATA), que recebe os dados da cor. Como cada cor tem 16 bits, `$2122` exige duas escritas consecutivas de 8 bits (primeiro o byte baixo, depois o byte alto), disparando um autoincremento automático no ponteiro de `$2121` após a segunda escrita.

```65816
; Definindo a cor mestre de fundo (Índice 0) como Vermelho puro
LDA #$00
STA $2121      ; Seleciona o índice 0 da CGRAM (CGADD)

LDA #$1F       ; Byte baixo da cor (Vermelho puro)
STA $2122      ; Primeira escrita em CGDATA
LDA #$00       ; Byte alto da cor
STA $2122      ; Segunda escrita: consolida a cor e avança o ponteiro
```

Aproveitando esse autoincremento de `\$2122`, podemos definir o índice inicial em `\$2121` uma única vez e carregar paletas inteiras em sequência (via loop ou DMA), desde que a operação ocorra estritamente nas janelas de inatividade de vídeo.
