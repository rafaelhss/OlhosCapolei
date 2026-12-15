import sys
from collections import deque
from PIL import Image

COLS = 64
ROWS = 128
TOLERANCIA_FUNDO = 35  # Margem para variações leves de branco/cinza no fundo


def cor_parecida(c1, c2, tol=TOLERANCIA_FUNDO):
    return (
        abs(c1[0] - c2[0]) <= tol
        and abs(c1[1] - c2[1]) <= tol
        and abs(c1[2] - c2[2]) <= tol
    )


def remover_fundo_bordas(img_rgb):
    """Faz flood fill a partir dos 4 cantos para isolar o fundo sem furar brilhos internos."""
    w, h = img_rgb.size
    pixels = img_rgb.load()
    mascara_fundo = [[False] * w for _ in range(h)]
    fila = deque()

    # Inicia o flood fill pelos 4 cantos da imagem
    cantos = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    cor_ref = pixels[0, 0]

    for cx, cy in cantos:
        if cor_parecida(pixels[cx, cy], cor_ref):
            mascara_fundo[cy][cx] = True
            fila.append((cx, cy))

    while fila:
        x, y = fila.popleft()
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not mascara_fundo[ny][nx]:
                if cor_parecida(pixels[nx, ny], cor_ref):
                    mascara_fundo[ny][nx] = True
                    fila.append((nx, ny))

    return mascara_fundo


def codificar_tile_4bpp(pixels_64):
    """Converte uma lista de 64 índices (8x8) em 32 bytes 4BPP Planar do SNES."""
    dados = bytearray()
    for y in range(8):
        bp0 = bp1 = 0
        for x in range(8):
            cor = pixels_64[y * 8 + x]
            bit = 7 - x
            bp0 |= ((cor >> 0) & 1) << bit
            bp1 |= ((cor >> 1) & 1) << bit
        dados.extend([bp0, bp1])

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

    # 2. Remove o fundo externo via flood fill antes de quantizar
    mascara_fundo = remover_fundo_bordas(img_limpa)

    # 3. Quantiza apenas o personagem para 15 cores (reservando o índice 0 para transparência)
    img_quant = img_limpa.quantize(
        colors=15, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )
    paleta_bruta = img_quant.getpalette()[: 15 * 3]
    cores_personagem = [
        tuple(paleta_bruta[i : i + 3]) for i in range(0, len(paleta_bruta), 3)
    ]

    # Monta a paleta final de 16 cores: Índice 0 = Magenta (transparência no YY-CHR)
    cores = [(255, 0, 255)] + cores_personagem

    # Remapeia os pixels: fundo vira 0, personagem vai de 1 a 15
    pixels_quant = list(img_quant.getdata())
    pixels = []
    for y in range(ROWS):
        for x in range(COLS):
            if mascara_fundo[y][x]:
                pixels.append(0)
            else:
                pixels.append(pixels_quant[y * COLS + x] + 1)

    # 4. Monta a grade de 16x16 tiles (Bloco 1 em $00, Bloco 2 em $80)
    chr_data = bytearray()
    tile_vazio = bytes(32)

    for ty in range(0, 64, 8):
        for tx in range(0, 64, 8):
            tile = [
                pixels[(ty + y) * COLS + (tx + x)]
                for y in range(8)
                for x in range(8)
            ]
            chr_data.extend(codificar_tile_4bpp(tile))
        chr_data.extend(tile_vazio * 8)

    for ty in range(64, 128, 8):
        for tx in range(0, 64, 8):
            tile = [
                pixels[(ty + y) * COLS + (tx + x)]
                for y in range(8)
                for x in range(8)
            ]
            chr_data.extend(codificar_tile_4bpp(tile))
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

    # 6. Salva o preview 64x128 com canal alfa real (fundo transparente)
    img_rgba = Image.new("RGBA", (COLS, ROWS))
    for i, idx in enumerate(pixels):
        x, y = i % COLS, i // COLS
        if idx == 0:
            img_rgba.putpixel((x, y), (0, 0, 0, 0))
        else:
            r, g, b = cores[idx]
            img_rgba.putpixel((x, y), (r, g, b, 255))
    img_rgba.save(f"{saida_base}_64x128.png")
    print(f"Gerado com fundo removido: {saida_base}.chr, {saida_base}.pal e {saida_base}_64x128.png")


if __name__ == "__main__":
    arquivo = sys.argv[1] if len(sys.argv) > 1 else "BritOKG"
    gerar_yychr_organizado(arquivo, saida_base="britney_snes")

