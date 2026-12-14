---
layout: post
title: "Gerando imagem do yychr com img de IA e grid pixel a pixel"
date: 2026-12-13
categories: yychr pixel art
---

# Devlog SNES: Convertendo Pixel Art com Grade de IA para 4BPP Planar no YY-CHR

## O Desafio: Da Arte Gerada por IA ao Hardware do Super Nintendo

Ferramentas modernas de geração de imagem conseguem criar ilustrações no estilo *pixel art* com ótimo apelo visual, mas os arquivos resultantes estão longe de serem utilizáveis diretamente em um console de 16 bits como o Super Nintendo. Quando geramos o sprite da personagem (64x128 pixels lógicos), esbarramos em três problemas clássicos de engenharia gráfica retrô:

1. **Resolução física inflada:** Cada "pixel" visível na arte ocupa, na verdade, um bloco de vários pixels reais na imagem exportada, muitas vezes com suavização (*anti-aliasing*) nas bordas.
2. **Excesso de cores:** O SNES trabalha com paletas de 4 bits por pixel (**4BPP**), o que limita cada sprite a **15 cores visíveis mais a cor de transparência** obrigatoriamente alocada no índice `0`.
3. **Organização de VRAM e Tiles:** O chip gráfico do SNES (PPU) não lê imagens lineares; ele lê blocos de **8x8 pixels (tiles)** codificados em formato planar, e sprites grandes (como 64x64) precisam estar alinhados em endereços específicos da VRAM para serem endereçados corretamente via OAM.

---

## Etapa 1: A Estratégia da Grade Explícita (64x128)

Reduzir diretamente uma imagem de alta resolução usando filtros tradicionais (como *Bilinear* ou *Bicubic*) mistura pixels vizinhos e destrói o contorno do sprite. Mesmo o filtro *Nearest-Neighbor* pode errar o alinhamento se as proporções da imagem não forem múltiplos exatos da grade original.

Para resolver isso na raiz, aplicamos uma **grade visual diretamente sobre a arte**, dividindo o personagem em exatamente **64 colunas por 128 linhas** (o equivalente a dois blocos verticais de 64x64 pixels, ou 8x16 tiles).

Embora as linhas cinzas da grade pareçam um obstáculo à primeira vista, elas criam uma referência geométrica perfeita: se sabemos que a imagem inteira possui exatamente `64` quadrados na horizontal e `128` na vertical, basta instruir um script a **ignorar as bordas e amostrar exclusivamente o pixel central de cada célula**.

---

## Etapa 2: O Pipeline de Conversão em Python

Para automatizar a limpeza da grade, a redução de paleta e a montagem da memória de vídeo, desenvolvemos o script `converteBritOK.py` utilizando apenas a biblioteca `Pillow` (`PIL`). O processamento ocorre em quatro fases:

### 1. Amostragem Central (Remoção da Grade)
Dividimos a largura e a altura originais da imagem pelo número de colunas (`64`) e linhas (`128`) para encontrar o tamanho exato de cada célula (`passo_x` e `passo_y`). Ao somar `0.5` antes de multiplicar pelo passo, o algoritmo lê o ponto exato no meio de cada quadrado, descartando 100% das linhas da grade sem borramento.

### 2. Quantização e Transparência no Índice 0
Utilizamos o método `MEDIANCUT` sem *dithering* para reduzir a imagem a 16 cores sólidas. Em seguida, verificamos qual índice da paleta foi atribuído ao pixel `(0, 0)` (o fundo branco no canto superior esquerdo). Caso ele não seja o índice `0`, o script troca as posições na tabela de cores e remapeia todos os pixels da imagem, garantindo que a transparência do SNES funcione nativamente.

### 3. Codificação 4BPP Planar do SNES
Diferente de formatos modernos onde cada pixel ocupa um byte contínuo, um tile 8x8 em **4BPP Planar** ocupa **32 bytes** divididos em dois pares de *bitplanes*:
* **Primeiros 16 bytes:** Armazenam os bits 0 e 1 de cada linha do tile (intercalando `bp0` e `bp1` linha a linha).
* **Últimos 16 bytes:** Armazenam os bits 2 e 3 de cada linha do tile (intercalando `bp2` e `bp3` linha a linha).

### 4. Alinhamento em Blocos 64x64 (`$00` e `$80`) no YY-CHR
A grade de visualização padrão do YY-CHR possui **16 tiles de largura** (128 pixels). Como cada metade do nosso personagem tem **64 pixels de largura** (8 tiles), gravar os tiles sequencialmente faria com que as duas metades ficassem misturadas na mesma faixa horizontal.

Para manter a organização limpa na VRAM:
* Gravamos as 8 linhas superiores (64x64 pixels, parte de cima do corpo) nas colunas `0` a `7` e preenchemos as colunas `8` a `15` com **tiles vazios** (32 bytes zerados). Isso ocupa exatamente os endereços **`$00` a `$7F`**.
* Gravamos as 8 linhas inferiores (64x64 pixels, pernas) logo na sequência. Com o preenchimento anterior, o segundo bloco começa matematicamente no índice **`$80`**, facilitando a montagem de metasprites 64x64 no código Assembly.

---

## Código Completo (`converteBritOK.py`)

```python
import sys
from PIL import Image

COLS = 64
ROWS = 128


def codificar_tile_4bpp(pixels_64):
    """Converte uma lista de 64 índices (8x8) em 32 bytes 4BPP Planar do SNES."""
    dados = bytearray()
    # Bitplanes 0 e 1
    for y in range(8):
        bp0 = bp1 = 0
        for x in range(8):
            cor = pixels_64[y * 8 + x]
            bit = 7 - x
            bp0 |= ((cor >> 0) & 1) << bit
            bp1 |= ((cor >> 1) & 1) << bit
        dados.extend([bp0, bp1])

    # Bitplanes 2 e 3
    for y in range(8):
        bp2 = bp3 = 0
        for x in range(8):
            cor = pixels_64[y * 8 + x]
            bit = 7 - x
            bp2 |= ((cor >> 2) & 1) << bit
            bp3 |= ((cor >> 3) & 1) << bit
        dados.extend([bp2, bp3])
    return dados


def gerar_yychr_organizado(caminho_img, saida_base="britney_snes"):
    img = Image.open(caminho_img).convert("RGB")

    # 1. Amostra o centro de cada quadrado da grade (64x128)
    passo_x = img.width / COLS
    passo_y = img.height / ROWS
    img_limpa = Image.new("RGB", (COLS, ROWS))

    for y in range(ROWS):
        for x in range(COLS):
            cx = int((x + 0.5) * passo_x)
            cy = int((y + 0.5) * passo_y)
            img_limpa.putpixel((x, y), img.getpixel((cx, cy)))

    # 2. Quantiza para 16 cores (1 transparente + 15 cores)
    img_quant = img_limpa.quantize(
        colors=16, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )

    # 3. Garante que o fundo (0,0) seja o índice 0 (transparente)
    pixels = list(img_quant.getdata())
    indice_fundo = pixels[0]
    paleta_bruta = img_quant.getpalette()[: 16 * 3]
    cores = [tuple(paleta_bruta[i : i + 3]) for i in range(0, len(paleta_bruta), 3)]

    if indice_fundo != 0:
        cores[0], cores[indice_fundo] = cores[indice_fundo], cores[0]
        mapa = {i: i for i in range(16)}
        mapa[0] = indice_fundo
        mapa[indice_fundo] = 0
        pixels = [mapa[p] for p in pixels]

    # 4. Monta a grade de 16 tiles de largura x 16 tiles de altura (256 tiles = $00 a $FF)
    chr_data = bytearray()
    tile_vazio = bytes(32)

    # Primeiro bloco 64x64 (metade superior: Y de 0 a 63) -> Tiles $00 a $7F
    for ty in range(0, 64, 8):
        for tx in range(0, 64, 8):
            tile = [pixels[(ty + y) * COLS + (tx + x)] for y in range(8) for x in range(8)]
            chr_data.extend(codificar_tile_4bpp(tile))
        # Completa os 8 tiles da direita da linha (colunas 8..15) com vazio
        chr_data.extend(tile_vazio * 8)

    # Segundo bloco 64x64 (metade inferior: Y de 64 a 127) -> Começa exato em $80
    for ty in range(64, 128, 8):
        for tx in range(0, 64, 8):
            tile = [pixels[(ty + y) * COLS + (tx + x)] for y in range(8) for x in range(8)]
            chr_data.extend(codificar_tile_4bpp(tile))
        # Completa os 8 tiles da direita da linha (colunas 8..15) com vazio
        chr_data.extend(tile_vazio * 8)

    with open(f"{saida_base}.chr", "wb") as f:
        f.write(chr_data)

    # 5. Salva o .pal (RGB 24-bit para o YY-CHR)
    pal_data = bytearray()
    for r, g, b in cores:
        pal_data.extend([r, g, b])
    pal_data.extend([0] * (256 * 3 - len(pal_data)))

    with open(f"{saida_base}.pal", "wb") as f:
        f.write(pal_data)

    # 6. Salva o preview 64x128 (1:1)
    img_preview = Image.new("P", (COLS, ROWS))
    img_preview.putpalette([c for cor in cores for c in cor])
    img_preview.putdata(pixels)
    img_preview.save(f"{saida_base}_64x128.png")
    print(f"Gerado: {saida_base}.chr (8KB, bloco 1 em $00 e bloco 2 em $80)")


if __name__ == "__main__":
    arquivo = sys.argv[1] if len(sys.argv) > 1 else "BritOKG"
    gerar_yychr_organizado(arquivo, saida_base="britney_snes")
```

---

## Resultado Final

Ao executar `python3 converteBritOK.py BritOKG` no terminal, o pipeline gera três saídas:

* **`britney_snes.chr` (8.192 bytes):** Banco gráfico pronto para ser aberto no YY-CHR no modo `4BPP SNES`, com o tronco perfeitamente alinhado a partir do tile `\$00` e as pernas iniciando no tile `\$80`.
* **`britney_snes.pal`:** Paleta RGB indexada para visualização imediata no editor.
* **`britney_snes_64x128.png`:** Versão limpa em escala real 1:1, sem a grade e já restrita às 16 cores da paleta.

