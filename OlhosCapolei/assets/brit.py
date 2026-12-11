import os

def swap_chr_and_pal(chr_in="britney.chr", pal_in="britney.pal", 
                     chr_out="britney_novo.chr", pal_out="britney_novo.pal", 
                     bpp=4):
    
    # 1. Processa o arquivo .chr
    if not os.path.exists(chr_in):
        print(f"Erro: Arquivo '{chr_in}' não encontrado.")
        return

    with open(chr_in, "rb") as f:
        chr_data = bytearray(f.read())

    bytes_per_tile = 32 if bpp == 4 else 16
    num_tiles = len(chr_data) // bytes_per_tile

    for t in range(num_tiles):
        offset = t * bytes_per_tile
        for y in range(8):
            p0 = chr_data[offset + y * 2]
            p1 = chr_data[offset + y * 2 + 1]
            p2 = chr_data[offset + 16 + y * 2] if bpp == 4 else 0
            p3 = chr_data[offset + 16 + y * 2 + 1] if bpp == 4 else 0

            new_p0, new_p1, new_p2, new_p3 = 0, 0, 0, 0

            for x in range(8):
                bit = 7 - x
                color = ((p0 >> bit) & 1) | \
                        (((p1 >> bit) & 1) << 1) | \
                        (((p2 >> bit) & 1) << 2) | \
                        (((p3 >> bit) & 1) << 3)

                # Troca índice 0 <-> 2
                if color == 0:
                    color = 2
                elif color == 2:
                    color = 0

                if color & 1: new_p0 |= (1 << bit)
                if color & 2: new_p1 |= (1 << bit)
                if color & 4: new_p2 |= (1 << bit)
                if color & 8: new_p3 |= (1 << bit)

            chr_data[offset + y * 2] = new_p0
            chr_data[offset + y * 2 + 1] = new_p1
            if bpp == 4:
                chr_data[offset + 16 + y * 2] = new_p2
                chr_data[offset + 16 + y * 2 + 1] = new_p3

    with open(chr_out, "wb") as f:
        f.write(chr_data)
    print(f"Gráfico salvo: '{chr_out}' ({num_tiles} tiles em {bpp}bpp).")

    # 2. Processa o arquivo .pal (BGR555 = 2 bytes por cor)
    if os.path.exists(pal_in):
        with open(pal_in, "rb") as f:
            pal_data = bytearray(f.read())

        colors_per_subpal = 16 if bpp == 4 else 4
        bytes_per_subpal = colors_per_subpal * 2
        num_subpals = len(pal_data) // bytes_per_subpal

        for s in range(num_subpals):
            base = s * bytes_per_subpal
            idx0 = base + (0 * 2)
            idx2 = base + (2 * 2)

            # Inverte os 2 bytes (Little-Endian) da cor 0 com a cor 2
            pal_data[idx0 : idx0 + 2], pal_data[idx2 : idx2 + 2] = \
                pal_data[idx2 : idx2 + 2], pal_data[idx0 : idx0 + 2]

        with open(pal_out, "wb") as f:
            f.write(pal_data)
        print(f"Paleta salva:  '{pal_out}' ({num_subpals} subpaletas invertidas).")
    else:
        print(f"Aviso: '{pal_in}' não encontrado. Apenas o .chr foi gerado.")

if __name__ == "__main__":
    # Mude para bpp=2 se o gráfico for de BG3 (4 cores)
    swap_chr_and_pal(bpp=4)

