import math
import os

# ==========================================
# CONFIGURAÇÕES PRINCIPAIS
# ==========================================
ARQUIVO_ENTRADA = "SpritesBig10.vra"
ARQUIVO_SAIDA = "SpritesBig10_rotacionado.vra"

ANGULO_GRAUS = 30      # Positivo = sentido horário | Negativo = anti-horário
ESCALA = 0.9           # Ex: 0.90 reduz 10% para não cortar os cantos ao girar
OFFSET_X = 0           # Ajuste fino horizontal em pixels (+ direita, - esquerda)
OFFSET_Y = 0           # Ajuste fino vertical em pixels (+ baixo, - cima)

# Bloco 1: 4x4 tiles de 8x8 (32x32 pixels)
BLOCO_1_ORIGEM  = [[0x00, 0x02], [0x20, 0x22]]
BLOCO_1_DESTINO = [[0x04, 0x06], [0x24, 0x26]]

# Bloco 2: 4x4 tiles de 8x8 (32x32 pixels)
BLOCO_2_ORIGEM  = [[0x40, 0x42], [0x60, 0x62]]
BLOCO_2_DESTINO = [[0x44, 0x46], [0x64, 0x66]]
# ==========================================

def decodificar_tile_4bpp(tile_bytes):
    matriz = [[0] * 8 for _ in range(8)]
    for y in range(8):
        b0, b1 = tile_bytes[y * 2], tile_bytes[y * 2 + 1]
        b2, b3 = tile_bytes[16 + y * 2], tile_bytes[16 + y * 2 + 1]
        for x in range(8):
            bit = 7 - x
            matriz[y][x] = (
                ((b0 >> bit) & 1) |
                (((b1 >> bit) & 1) << 1) |
                (((b2 >> bit) & 1) << 2) |
                (((b3 >> bit) & 1) << 3)
            )
    return matriz

def codificar_tile_4bpp(matriz):
    tile_bytes = bytearray(32)
    for y in range(8):
        b0 = b1 = b2 = b3 = 0
        for x in range(8):
            cor = matriz[y][x]
            bit = 7 - x
            b0 |= ((cor >> 0) & 1) << bit
            b1 |= ((cor >> 1) & 1) << bit
            b2 |= ((cor >> 2) & 1) << bit
            b3 |= ((cor >> 3) & 1) << bit
        tile_bytes[y * 2], tile_bytes[y * 2 + 1] = b0, b1
        tile_bytes[16 + y * 2], tile_bytes[16 + y * 2 + 1] = b2, b3
    return tile_bytes

def ler_bloco_16x16(vram, indice_base):
    offsets = [(0, 0, 0), (1, 0, 8), (16, 8, 0), (17, 8, 8)]
    bloco = [[0] * 16 for _ in range(16)]
    for off_tile, off_y, off_x in offsets:
        pos = (indice_base + off_tile) * 32
        tile = decodificar_tile_4bpp(vram[pos : pos + 32])
        for y in range(8):
            for x in range(8):
                bloco[off_y + y][off_x + x] = tile[y][x]
    return bloco

def gravar_bloco_16x16(vram, indice_base, bloco):
    offsets = [(0, 0, 0), (1, 0, 8), (16, 8, 0), (17, 8, 8)]
    for off_tile, off_y, off_x in offsets:
        tile = [[bloco[off_y + y][off_x + x] for x in range(8)] for y in range(8)]
        pos = (indice_base + off_tile) * 32
        vram[pos : pos + 32] = codificar_tile_4bpp(tile)

def transformar_32x32(canvas):
    tamanho = 32
    centro = (tamanho - 1) / 2.0
    theta = math.radians(-ANGULO_GRAUS)
    cos_t = math.cos(theta) / ESCALA
    sin_t = math.sin(theta) / ESCALA

    resultado = [[0] * tamanho for _ in range(tamanho)]
    for y in range(tamanho):
        for x in range(tamanho):
            dx = x - centro - OFFSET_X
            dy = y - centro - OFFSET_Y
            src_x = round(centro + (dx * cos_t - dy * sin_t))
            src_y = round(centro + (dx * sin_t + dy * cos_t))
            if 0 <= src_x < tamanho and 0 <= src_y < tamanho:
                resultado[y][x] = canvas[src_y][src_x]
    return resultado

def processar_bloco(vram, origem, destino):
    canvas = [[0] * 32 for _ in range(32)]
    for l in range(2):
        for c in range(2):
            b = ler_bloco_16x16(vram, origem[l][c])
            for y in range(16):
                for x in range(16):
                    canvas[l * 16 + y][c * 16 + x] = b[y][x]

    rot = transformar_32x32(canvas)

    for l in range(2):
        for c in range(2):
            b = [[rot[l * 16 + y][c * 16 + x] for x in range(16)] for y in range(16)]
            gravar_bloco_16x16(vram, destino[l][c], b)

def main():
    if not os.path.exists(ARQUIVO_ENTRADA):
        print(f"Erro: '{ARQUIVO_ENTRADA}' não encontrado.")
        return

    with open(ARQUIVO_ENTRADA, "rb") as f:
        vram = bytearray(f.read())

    processar_bloco(vram, BLOCO_1_ORIGEM, BLOCO_1_DESTINO)
    processar_bloco(vram, BLOCO_2_ORIGEM, BLOCO_2_DESTINO)

    with open(ARQUIVO_SAIDA, "wb") as f:
        f.write(vram)

    print(f"Pronto! '{ARQUIVO_SAIDA}' gerado ({ANGULO_GRAUS}°).")

if __name__ == "__main__":
    main()

