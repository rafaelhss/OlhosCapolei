---
layout: post
title: "Escrita de 16 bits na VRAM usando VMDATAL ($2118), VMDATAH ($2119) e VMAINC ($2115)"
date: 2026-10-05
categories: snes 65816
---

Durante o estudo da rotina de carregamento de tiles de sprites (`VRAMLoop`), foi necessário entender o funcionamento dos registradores `VMDATAL` (`$2118`) e `VMDATAH` (`$2119`) e por que os dados precisam ser escritos em duas etapas distintas antes de o endereço da memória de vídeo avançar.

Embora a VRAM do SNES opere com palavras de 16 bits, o barramento de dados da CPU 65816 transfere 8 bits por vez, exigindo a divisão da escrita entre o byte baixo (`VMDATAL`) e o byte alto (`VMDATAH`). Além disso, o comportamento do ponteiro de endereço configurado em `VMADDL` (`$2116`) e `VMADDH` (`$2117`) depende diretamente do registrador `VMAINC` (`$2115`), que controla o auto-incremento da VRAM.

```65816
        stz VMADDL              ; Define endereço inicial da VRAM em \$0000
        stz VMADDH
        lda #\$80
        sta VMAINC              ; Auto-incrementa o endereço após escrever em VMDATAH
        ; Dentro do loop de transferência:
        lda SpriteData, X
        sta VMDATAL             ; Grava byte baixo (endereço VRAM não muda)
        inx
        lda SpriteData, X
        sta VMDATAH             ; Grava byte alto e incrementa o endereço da VRAM em +1
```

Ao carregar `#$80` em `VMAINC`, o hardware do SNES é instruído a manter o endereço da VRAM estático após a escrita em `VMDATAL` e a incrementar o ponteiro em 1 apenas quando `VMDATAH` recebe o byte alto, consolidando a palavra de 16 bits corretamente na memória de vídeo.

Regra de ouro: com `VMAINC` configurado em `#$80`, escreva sempre em `VMDATAL` primeiro e em `VMDATAH` por último; inverter essa ordem incrementa o endereço prematuramente e corrompe os gráficos.