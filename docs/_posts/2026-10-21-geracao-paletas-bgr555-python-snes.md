---
layout: post
title: "Gerando Paletas BGR555 de 32 Bytes via Python para o SNES"
date: 2026-10-21
categories: snes 65816
---

As cores dos sprites exibidas no emulador e no Palette Viewer (linha `80` da CGRAM) estavam coerentes entre si, mas não correspondiam às cores visualizadas durante a edição no YY-CHR. Ao tentar exportar uma nova paleta pelo GIMP no Ubuntu, a ferramenta gerava dados brutos RGB de 24 bits incompatíveis com o formato esperado pelo `.incbin`.

O YY-CHR exibia uma paleta interna temporária de visualização diferente dos bytes realmente salvos no arquivo `.pal` em disco, enquanto editores de imagem comuns exportam 3 bytes por pixel. O hardware da PPU do SNES exige que cada paleta de sprite em 4BPP tenha exatamente 16 cores compactadas em 2 bytes cada (totalizando 32 bytes) no formato Little-Endian BGR555 (`0BBBBBGGGGGRRRRR`), sendo a cor 0 reservada para transparência.

```python
for r, g, b in cores_rgb:
    r5 = r >> 3
    g5 = g >> 3
    b5 = b >> 3
    snes_color = (b5 << 10) | (g5 << 5) | r5
    bytes_finais.extend(struct.pack('<H', snes_color))
```

Substituímos a exportação visual por um script Python (`gera_paleta.py`) que recebe uma lista textual de 16 tuplas RGB (0 a 255), desloca os bits de cada canal para 5 bits (`>> 3`), empacota no formato BGR555 de 16 bits e grava o binário exato de 32 bytes em `Sprites7.pal`, permitindo que o `Assets.s` o inclua diretamente via `.incbin` e o `Init.s` carregue os `\$20` bytes no índice `\$80` da CGRAM.

Controlar paletas do SNES via script em formato textual elimina inconsistências de exportação de editores gráficos e garante o alinhamento exato dos 32 bytes exigidos pela CGRAM.