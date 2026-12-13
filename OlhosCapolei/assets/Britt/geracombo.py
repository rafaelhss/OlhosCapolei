from PIL import Image

# 1. Abre a imagem original com canal Alfa
img = Image.open("brittcombo.png").convert("RGBA")

# 2. CORTA TODO O ESPAÇO TRANSPARENTE VAZIO AO REDOR (Auto-Crop)
bbox = img.getbbox()
if bbox:
    img = img.crop(bbox)

# 3. Redimensiona para preencher o máximo de 64x128 mantendo a proporção
largura_alvo, altura_alvo = 64, 128
img = img.resize((largura_alvo, altura_alvo), Image.Resampling.NEAREST)

# Cria o canvas exato de 64x128 e centraliza
canvas = Image.new("RGBA", (largura_alvo, altura_alvo), (0, 0, 0, 0))
pos_x = (largura_alvo - img.width) // 2
pos_y = altura_alvo - img.height  # Alinha na base
canvas.paste(img, (pos_x, pos_y))

# 4. Define a paleta exata de 4 cores
paleta_rgb = [
    (255, 0, 255),  # Índice 0: Fundo transparente
    (24, 16, 16),   # Índice 1: Preto/Escuro
    (32, 168, 104), # Índice 2: Verde
    (248, 200, 136) # Índice 3: Pele/Loiro claro
]

out = Image.new("P", (largura_alvo, altura_alvo))
paleta_flat = []
for cor in paleta_rgb:
    paleta_flat.extend(cor)
paleta_flat.extend([0] * (768 - len(paleta_flat)))
out.putpalette(paleta_flat)

# 5. Mapeia os pixels
pixels_in = canvas.load()
pixels_out = out.load()

for y in range(altura_alvo):
    for x in range(largura_alvo):
        r, g, b, a = pixels_in[x, y]
        
        if a < 128:
            pixels_out[x, y] = 0
            continue
            
        luminancia = 0.299 * r + 0.587 * g + 0.114 * b
        
        if luminancia < 75:
            pixels_out[x, y] = 1
        elif g > r + 15 and g > b + 10:
            pixels_out[x, y] = 2
        elif luminancia > 145:
            pixels_out[x, y] = 3
        else:
            pixels_out[x, y] = 2 if g >= r else 1

out.save("britney_64x128_2bpp.png")
print(f"Gerado com sucesso! Tamanho ocupado: {img.width}x{img.height} dentro de 64x128.")

