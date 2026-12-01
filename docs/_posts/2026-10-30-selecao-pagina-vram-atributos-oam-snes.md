---
layout: post
title: "Chaveamento de Planilhas na VRAM e Atributos de Sprite na OAM"
date: 2026-10-30
categories: snes 65816
---

Durante a renderização de armas no chão (`WeaponA`) em modo de sprite 16x16 (`OBJSEL`), o sprite aparecia na tela, mas exibia incorretamente o tile `$00` da primeira planilha gráfica em vez do tile `$6D` desejado, mesmo após testar o carregamento imediato como `#$6D6D`.

A causa raiz está no quarto byte de cada entrada da OAM (Atributos) e na organização da memória de vídeo do SNES. Com o herói carregado na Página 0 (`$0000`) e os gráficos secundários (VaderCrab e armas) carregados na Página 1 (`$1000`), a PPU exige que o **Bit 0** do byte de atributos esteja ativo para ler a segunda tabela. Quando o acumulador estava em 8 bits (`.a8`) e recebia `$00` nos atributos, o hardware buscava o gráfico na planilha errada.

```65816
lda WeaponA + WeaponStruct::Tile_ID  ; Carrega o Tile ID ($6D)
sta OAMMIRROR, x
inx

lda #$01                             ; Ativa o Bit 0 (Page Selection = 1)
sta OAMMIRROR, x
inx
```

Para resolver de forma definitiva e limpa em modo `.a8`, separamos explicitamente a escrita do Tile ID (`$6D`) da escrita do byte de atributos, fixando o valor `#$01` no quarto byte da OAM. Isso garantiu que a PPU apontasse para o offset `$1000` da VRAM.

**Regra de ouro:** Sempre que os gráficos de objetos ou inimigos estiverem na segunda metade da área de sprites da VRAM (`$1000`), o Bit 0 do byte de atributos na OAM (`#$01`) precisa estar ligado, e para espelhar horizontalmente mantendo a página, basta somar o bit de flip (`#$41`).