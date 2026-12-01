---
layout: post
title: "A divisão rígida da CGRAM: metade inferior para cenários e superior para sprites"
date: 2026-10-05
categories: snes 65816
---

Durante o estudo sobre paletas de cores BGR555 na CGRAM (256 cores totais), surgiu a dúvida se separar os índices `$00`~`$7F` para cenários e `$80`~`$FF` para sprites era apenas uma convenção de organização ou uma exigência do console.

Trata-se de uma regra rígida soldada fisicamente no chip de vídeo (PPU) do SNES. Ao ler os 3 bits de paleta de um objeto na memória OAM, o hardware aplica automaticamente uma soma fixa: `128 + (Paleta * 16)`. Como 128 equivale a `$80` em hexadecimal, o ponteiro de cores dos sprites é sempre jogado para a segunda metade da CGRAM.

```65816
lda #$80        ; Aponta diretamente para o início da Paleta 0 de Sprites
sta $2121       ; Registra o endereço na porta CGADD
lda #$ff        ; Byte baixo da cor branca ($7FFF)
sta $2122       ; Envia para CGDATA
lda #$7f        ; Byte alto da cor branca
sta $2122
```

Garantimos que todas as cores destinadas aos personagens e inimigos fossem gravadas a partir do índice `$80` via registrador `$2121` (`CGADD`), evitando que os sprites ficassem invisíveis ou com cores erradas ao lerem a área errada da memória.