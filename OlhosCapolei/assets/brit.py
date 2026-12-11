import shutil
from pathlib import Path

CHR_FILE = Path("britney.chr")
PAL_FILE = Path("britney.pal")

# Faz backup de segurança antes de alterar
shutil.copy2(CHR_FILE, CHR_FILE.with_suffix(".chr.bak"))

data = bytearray(CHR_FILE.read_bytes())

# Formato 2BPP GB / SNES 2BPP: cada linha de 8 pixels usa 2 bytes (plane0, plane1)
# Índice 0 = (p1=0, p0=0) <-> Índice 3 = (p1=1, p0=1)
# Trocar índice 0 e 3 equivale a inverter ambos os bitplanes onde p0 == p1
for i in range(0, len(data), 2):
    p0 = data[i]
    p1 = data[i + 1]
    new_p0 = 0
    new_p1 = 0

    for bit in range(8):
        mask = 1 << bit
        b0 = (p0 >> bit) & 1
        b1 = (p1 >> bit) & 1
        idx = (b1 << 1) | b0

        if idx == 0:
            idx = 3
        elif idx == 3:
            idx = 0

        if idx & 1:
            new_p0 |= mask
        if idx & 2:
            new_p1 |= mask

    data[i] = new_p0
    data[i + 1] = new_p1

CHR_FILE.write_bytes(data)
print(f"OK! Índices 0 e 3 invertidos em {CHR_FILE} (backup salvo em {CHR_FILE.with_suffix('.chr.bak')}).")

# Opcional: também troca as cores 0 e 3 (bytes 0..1 e 6..7) no britney.pal
if PAL_FILE.exists():
    shutil.copy2(PAL_FILE, PAL_FILE.with_suffix(".pal.bak"))
    pal = bytearray(PAL_FILE.read_bytes())
    if len(pal) >= 8:
        pal[0:2], pal[6:8] = pal[6:8], pal[0:2]
        PAL_FILE.write_bytes(pal)
        print(f"OK! Cores 0 e 3 também invertidas em {PAL_FILE}.")

