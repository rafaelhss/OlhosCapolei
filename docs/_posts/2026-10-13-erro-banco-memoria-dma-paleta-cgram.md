---
layout: post
title: "Corrigindo Uninitialized memory read e paleta preta via DMA na CGRAM"
date: 2026-10-13
categories: snes 65816
---

Mesmo após gerar os arquivos binários `.bin` e `.pal` corretamente e incluí-los no projeto, o emulador Mesen exibia a tela preta, mantinha todos os índices do Palette Viewer zerados (`#000000`) e disparava avisos de `[CPU] Uninitialized memory read`.

Na arquitetura 65816 do SNES, a memória é segmentada em bancos de 64KB. Quando o código em Assembly configura uma transferência DMA para enviar os 32 bytes da paleta para a CGRAM (`$2122`), carregar apenas o endereço de 16 bits do label no registrador de origem (`$4302`) sem especificar o byte do banco (`$4304`) faz com que o hardware leia dados de um banco vazio da memória, resultando em leitura não inicializada e paleta preta.

```65816
    lda #$80           ; Índice 128 da CGRAM (início das paletas de Sprites)
    sta $2121
    lda #$02           ; Modo DMA: 2 bytes para registrador único
    sta $4300
    lda #$22           ; Destino: $2122 (CGRAM Data Write)
    sta $4301
    ldx #BoyPalette    ; Endereço de 16 bits dos dados na ROM
    stx $4302
    lda #:BoyPalette   ; Extrai e carrega o byte do banco correto da ROM
    sta $4304
    ldx #32            ; Tamanho: 16 cores * 2 bytes (BGR555)
    stx $4305
    lda #$01           ; Dispara transferência no canal 0 de DMA
    sta $420B
```

Para resolver o problema, garantimos a inclusão dos binários em uma seção `superfree` no arquivo de assets e passamos explicitamente o banco de memória utilizando o operador `:` (`lda #:BoyPalette`) para o registrador `\$4304` antes de acionar o DMA em `\$420B`.

Regra de ouro: Em transferências DMA no 65816, sempre preencha o registrador de banco (`\$4304`) junto com o endereço de 16 bits (`\$4302`) para evitar leituras em bancos vazios.