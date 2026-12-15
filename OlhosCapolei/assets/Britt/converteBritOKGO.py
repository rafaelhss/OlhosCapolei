import sys
from collections import deque
from PIL import Image

ARQUIVO_ENTRADA = "britGO.png"
SAIDA_BASE = "britney_gb"
COLS = 64
ROWS = 64
TOLERANCIA_FUNDO = 35


def cor_parecida(c1, c2, tol=TOLERANCIA_FUNDO):
    return (
        abs(c1[0] - c2[0]) <= tol
        and abs(c1[1] - c2[1]) <= tol
        and abs(c1[2] - c2[2]) <= tol
    )


def remover_fundo_bordas(img_rgb):
    """Isola o fundo externo a partir dos 4 cantos."""
    w, h = img_rgb.size
    pixels = img_rgb.load()
    mascara_fundo = [[False] * w for _ in range(h)]
    fila = deque()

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

    return mascara_fundo, cor_ref


def cor_mais_proxima(rgb, paleta):
    melhor_idx = 0
    menor_dist = float("inf")
    for idx, (pr, pg, pb) in enumerate(paleta):
        dist = (rgb[0] - pr) ** 2 + (rgb[1] - pg) ** 2 + (rgb[2] - pb) ** 2
        if dist < menor_dist:
            menor_dist = dist
            melhor_idx = idx
    return melhor_idx


def codificar_tile_2bpp_gb(pixels_64):
    """Converte 64 índices (8x8) em 16 bytes 2BPP GB."""
    dados = bytearray()
    for y in range(8):
        bp0 = bp1 = 0
        for x in range(8):
            cor = pixels_64[y * 8 + x] & 0x03
            bit = 7 - x
            bp0 |= ((cor >> 0) & 1) << bit
            bp1 |= ((cor >> 1) & 1) << bit
        dados.extend([bp0, bp1])
    return dados


def gerar_yychr_2bpp(caminho_img=ARQUIVO_ENTRADA, saida_base=SAIDA_BASE):
    img = Image.open(caminho_img).convert("RGB")

    # 1. Garante matriz exata de 64x64
    if img.size == (COLS, ROWS):
        img_limpa = img
    else:
        passo_x = img.width / COLS
        passo_y = img.height / ROWS
        img_limpa = Image.new("RGB", (COLS, ROWS))
        for y in range(ROWS):
            for x in range(COLS):
                cx = int((x + 0.5) * passo_x)
                cy = int((y + 0.5) * passo_y)
                img_limpa.putpixel((x, y), img.getpixel((cx, cy)))

    # 2. Separa o fundo externo (Índice 0)
    mascara_fundo, cor_fundo = remover_fundo_bordas(img_limpa)

    # 3. Quantiza APENAS os pixels do personagem em 3 cores (Índices 1, 2 e 3)
    pixels_personagem = [
        img_limpa.getpixel((x, y))
        for y in range(ROWS)
        for x in range(COLS)
        if not mascara_fundo[y][x]
    ]

    img_fg = Image.new("RGB", (len(pixels_personagem), 1))
    img_fg.putdata(pixels_personagem)
    img_quant = img_fg.quantize(
        colors=3, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )

    paleta_bruta = img_quant.getpalette()[: 3 * 3]
    cores_fg = [
        tuple(paleta_bruta[i : i + 3]) for i in range(0, len(paleta_bruta), 3)
    ]
    # Ordena do mais escuro (contorno preto) para o mais claro (pele e amarelo)
    cores_fg.sort(key=lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2])

    # Paleta final com todas as 4 cores reais (0 = fundo, 1 = preto, 2 = pele, 3 = amarelo)
    cores = [cor_fundo] + cores_fg

    pixels = []
    for y in range(ROWS):
        for x in range(COLS):
            if mascara_fundo[y][x]:
                pixels.append(0)
            else:
                rgb = img_limpa.getpixel((x, y))
                pixels.append(cor_mais_proxima(rgb, cores_fg) + 1)

    # 4. Grava 64x64 (8x8 tiles de 16 bytes) alinhado à esquerda na grade de 16 colunas do YY-CHR
    chr_data = bytearray()
    tile_vazio = bytes(16)

    for ty in range(0, ROWS, 8):
        for tx in range(0, COLS, 8):
            tile = [
                pixels[(ty + y) * COLS + (tx + x)]
                for y in range(8)
                for x in range(8)
            ]
            chr_data.extend(codificar_tile_2bpp_gb(tile))
        chr_data.extend(tile_vazio * 8)

    with open(f"{saida_base}.chr", "wb") as f:
        f.write(chr_data)

    # 5. Salva o .pal com as 4 cores
    pal_data = bytearray()
    for r, g, b in cores:
        pal_data.extend([r, g, b])
    pal_data.extend([0] * (256 * 3 - len(pal_data)))

    with open(f"{saida_base}.pal", "wb") as f:
        f.write(pal_data)

    # 6. Salva o preview 64x64 mantendo as 4 cores visíveis
    img_out = Image.new("RGB", (COLS, ROWS))
    for i, idx in enumerate(pixels):
        x, y = i % COLS, i // COLS
        img_out.putpixel((x, y), cores[idx])
    img_out.save(f"{saida_base}_64x64.png")
    print(f"Sucesso: 4 cores preservadas -> {cores}")


if __name__ == "__main__":
    arquivo = sys.argv[1] if len(sys.argv) > 1 else ARQUIVO_ENTRADA
    gerar_yychr_2bpp(arquivo, saida_base=SAIDA_BASE)

