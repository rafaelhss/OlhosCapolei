import shutil
from pathlib import Path

CHR_FILE = Path("britney.chr")
BACKUP_FILE = Path("britney.chr.bak")

# Índices $80 e $81 ficam logo após os 128 tiles ($00..$7F) do "GO GO GO!"
TILE_A_INDEX = 0x80
TILE_B_INDEX = 0x81

# Cada string tem 8 caracteres ('0'=transparente, '1'=borda suave, '2'=núcleo brilhante)
TILE_A_ROWS = (
    "00000121",
    "00001222",
    "00012221",
    "00122210",
    "01222100",
    "12221000",
    "22210000",
    "22100000",
)

TILE_B_ROWS = (
    "00012221",
    "00122222",
    "01222221",
    "12222210",
    "22222100",
    "22221000",
    "22210000",
    "22100000",
)


def encode_2bpp_tile(rows: tuple[str, ...]) -> bytes:
    """Converte 8 strings de 8 dígitos ('0'..'3') para 16 bytes 2BPP (formato SNES/GB)."""
    out = bytearray()
    for row in rows:
        bp0 = 0
        bp1 = 0
        for col, ch in enumerate(row):
            val = int(ch)
            bit = 7 - col
            if val & 1:
                bp0 |= 1 << bit
            if (val >> 1) & 1:
                bp1 |= 1 << bit
        out.append(bp0)
        out.append(bp1)
    return bytes(out)


def main():
    if not CHR_FILE.exists():
        print(f"Erro: arquivo '{CHR_FILE}' não encontrado no diretório atual.")
        return

    shutil.copy2(CHR_FILE, BACKUP_FILE)
    print(f"Backup criado: {BACKUP_FILE}")

    data = bytearray(CHR_FILE.read_bytes())

    tile_a_bytes = encode_2bpp_tile(TILE_A_ROWS)
    tile_b_bytes = encode_2bpp_tile(TILE_B_ROWS)

    required_size = (max(TILE_A_INDEX, TILE_B_INDEX) + 1) * 16
    if len(data) < required_size:
        data.extend(b"\x00" * (required_size - len(data)))

    offset_a = TILE_A_INDEX * 16
    offset_b = TILE_B_INDEX * 16

    data[offset_a : offset_a + 16] = tile_a_bytes
    data[offset_b : offset_b + 16] = tile_b_bytes

    CHR_FILE.write_bytes(data)
    print(f"Sucesso! Tiles injetados em '{CHR_FILE}':")
    print(f"  - Tile ${TILE_A_INDEX:02X} (offset 0x{offset_a:04X})")
    print(f"  - Tile ${TILE_B_INDEX:02X} (offset 0x{offset_b:04X})")


if __name__ == "__main__":
    main()

