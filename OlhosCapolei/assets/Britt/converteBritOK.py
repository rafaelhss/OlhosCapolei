from PIL import Image

COLS = 64
ROWS = 128


def gerar_yychr_grade_exata(caminho_img, saida_base="britney_snes"):
    img = Image.open(caminho_img).convert("RGB")

    # 1. Amostra exatamente o centro de cada um dos 64x128 quadrados da grade
    passo_x = img.width / COLS
    passo_y = img.height / ROWS
    img_limpa = Image.new("RGB", (COLS, ROWS))

    for y in range(ROWS):
        for x in range(COLS):
            cx = int((x + 0.5) * passo_x)
            cy = int((y + 0.5) * passo_y)
            img_limpa.putpixel((x, y), img.getpixel((cx, cy)))

    # 2. Quantiza para 16 cores (1 transparente + 15 cores) sem dithering
    img_quant = img_limpa.quantize(
        colors=16, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )

    # 3. Força a cor do fundo (canto superior esquerdo) para o índice 0 (transparência)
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

    # 4. Codifica os 128 tiles (8x16) no formato 4BPP Planar do SNES
    chr_data = bytearray()
    for ty in range(0, ROWS, 8):
        for tx in range(0, COLS, 8):
            tile = [
                pixels[(ty + y) * COLS + (tx + x)]
                for y in range(8)
                for x in range(8)
            ]

            # Bitplanes 0 e 1
            for y in range(8):
                bp0 = bp1 = 0
                for x in range(8):
                    cor = tile[y * 8 + x]
                    bit = 7 - x
                    bp0 |= ((cor >> 0) & 1) << bit
                    bp1 |= ((cor >> 1) & 1) << bit
                chr_data.extend([bp0, bp1])

            # Bitplanes 2 e 3
            for y in range(8):
                bp2 = bp3 = 0
                for x in range(8):
                    cor = tile[y * 8 + x]
                    bit = 7 - x
                    bp2 |= ((cor >> 2) & 1) << bit
                    bp3 |= ((cor >> 3) & 1) << bit
                chr_data.extend([bp2, bp3])

    with open(f"{saida_base}.chr", "wb") as f:
        f.write(chr_data)

    # 5. Salva o arquivo .pal (RGB 24-bit padrão do YY-CHR)
    pal_data = bytearray()
    for r, g, b in cores:
        pal_data.extend([r, g, b])
    pal_data.extend([0] * (256 * 3 - len(pal_data)))

    with open(f"{saida_base}.pal", "wb") as f:
        f.write(pal_data)

    # 6. Salva o PNG limpo 64x128 (1:1) para conferir o resultado sem a grade
    img_preview = Image.new("P", (COLS, ROWS))
    img_preview.putpalette([c for cor in cores for c in cor])
    img_preview.putdata(pixels)
    img_preview.save(f"{saida_base}_64x128.png")
    print(f"Arquivos gerados com sucesso: {saida_base}.chr, {saida_base}.pal e {saida_base}_64x128.png")


if __name__ == "__main__":
    gerar_yychr_grade_exata("BritOKGrid.png", saida_base="britney_snes")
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

