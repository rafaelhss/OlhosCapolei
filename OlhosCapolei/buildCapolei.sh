#!/bin/bash

# Exit imediatamente se qualquer comando falhar
set -e

# 1. Gera o sufixo temporal no formato DDMMYYhhmm (Dia, Mês, Ano, Hora, Minuto)
TIMESTAMP=$(date +"%d%m%y%H%M")
ROM_NAME="capolei${TIMESTAMP}.smc"

echo "========================================"
echo "⚙️  Configurando e compilando OlhosCapolei [Build: $ROM_NAME]..."
echo "========================================"

cmake -S . -B build
cmake --build build -t clean
cmake --build build

echo "========================================"
echo "✅ Compilação concluída com sucesso!!!!"

# --- RELATÓRIO DE OCUPAÇÃO DE MEMÓRIA ---
# --- RELATÓRIO INTELIGENTE DE OCUPAÇÃO DE MEMÓRIA ---
if [ -f "build/mapa.txt" ]; then
    echo "📊 Resumo de Ocupação de Memória:"
    grep -A 10 "Segment list:" build/mapa.txt

    awk '
    function hex2dec(h,    i, n, c) {
        h = toupper(h)
        n = 0
        for (i = 1; i <= length(h); i++) {
            c = index("0123456789ABCDEF", substr(h, i, 1)) - 1
            if (c >= 0) n = n * 16 + c
        }
        return n
    }
    /^CODE |^RODATA |^SPRITEDATA |^HEADER / {
        name  = $1
        start = hex2dec($2)
        end   = hex2dec($3)

        if (name == "HEADER") {
            header_start = start
        } else if (start >= 32768 && start < 65472) {
            if (end > rom0_last_end) rom0_last_end = end
        } else if (start >= 98304 && start < 131072) {
            if (end > rom1_last_end) rom1_last_end = end
        }
    }
    END {
        print "----------------------------------------"
        if (header_start > 0 && rom0_last_end > 0) {
            free0 = header_start - rom0_last_end - 1
            pct0  = ((32704 - free0) / 32704) * 100
            printf "📏 ROM0 Livre antes do HEADER: %d bytes (%.1f%% usado)\n", free0, pct0
            if (free0 < 256) {
                print "⚠️  ALERTA: ROM0 quase cheio! Menos de 256 bytes livres."
            }
        }
        if (rom1_last_end > 0) {
            free1 = 131071 - rom1_last_end
            pct1  = ((32768 - free1) / 32768) * 100
            printf "📏 ROM1 Livre (Sprites/Dados): %d bytes (%.1f%% usado)\n", free1, pct1
        }
        print "========================================"
    }' build/mapa.txt
fi

# ----------------------------------------

echo "========================================"

echo ""
echo "================================================================="
echo "  RELATÓRIO DE OCUPAÇÃO DE BANCOS ROM (32 KB / 32.768 bytes)"
echo "================================================================="
awk '
function hex2dec(hex,    i, n, c, val) {
    hex = toupper(hex)
    val = 0
    for (i = 1; i <= length(hex); i++) {
        c = substr(hex, i, 1)
        n = index("0123456789ABCDEF", c) - 1
        if (n >= 0) val = val * 16 + n
    }
    return val
}
/^Segment list:/ { in_seg = 1; next }
/^Exports list/  { in_seg = 0 }
in_seg && /^[A-Z0-9_]+[[:space:]]+[0-9A-Fa-f]{6}[[:space:]]+/ {
    start = hex2dec($2)
    size  = hex2dec($4)
    if (start >= 32768) { # >= $008000 (ignora BSS na WRAM)
        bank = int(start / 65536)
        if (bank >= 0 && bank <= 3) {
            used[bank] += size
        }
    }
}
END {
    total = 32768
    for (b = 0; b <= 3; b++) {
        u = used[b] + 0
        free = total - u
        pct = (u / total) * 100
        printf "  ROM%-3d ($%02X:8000) | Usado: %5d bytes (%5.1f%%) | Livre: %5d bytes\n", b, b, u, pct, free
    }
}' build/mapa.txt
echo "================================================================="



# Verifica se a ROM foi gerada antes de prosseguir
if [ ! -f "build/OlhosCapolei.smc" ]; then
    echo "❌ Erro: Arquivo build/OlhosCapolei.smc não foi encontrado."
    exit 1
fi

# =============================================================================
# 💾 PIPELINE: DETECÇÃO AVANÇADA DE SD CARD (EVERDRIVE) E EJECT SEGURO
# =============================================================================
SD_PATH=$(findmnt -ln -o TARGET | grep -E '^/(media|run/media|mnt)/' | head -n 1 || true)

if [ -n "$SD_PATH" ]; then
    SD_DEV=$(findmnt -n -o SOURCE "$SD_PATH" || true)
    echo "💾 Dispositivo detectado em: $SD_PATH ($SD_DEV)"
    
    echo "🔓 Remontando o cartão como Read-Write..."
    sudo mount -o remount,rw "$SD_PATH"
    
    echo "🧹 Limpando builds antigos do cartão..."
    rm -f "$SD_PATH"/OlhosCapolei* "$SD_PATH"/capolei*
    
    echo "🚀 Enviando $ROM_NAME para a raiz do cartão..."
    cp build/OlhosCapolei.smc "$SD_PATH/$ROM_NAME"
    
    # Força o Linux a descarregar o buffer de escrita no hardware físico
    sync
    echo "🎉 ROM $ROM_NAME atualizada com sucesso no seu Everdrive!"

    # Eject seguro via udisksctl
    if [ -n "$SD_DEV" ] && command -v udisksctl >/dev/null 2>&1; then
        echo "⏏️  Ejetando o SD Card com segurança..."
        udisksctl unmount -b "$SD_DEV" --no-user-interaction
        
        PARENT_DEV=$(lsblk -no PKNAME "$SD_DEV" 2>/dev/null | head -n 1 || true)
        if [ -n "$PARENT_DEV" ]; then
            udisksctl power-off -b "/dev/$PARENT_DEV" --no-user-interaction 2>/dev/null || true
        fi
        echo "✅ Pode puxar o cartão SD com segurança!"
    else
        sudo umount "$SD_PATH"
        echo "✅ Cartão desmontado com segurança!"
    fi
else
    echo "⚠️  Não foi possível detectar o SD Card automaticamente."
fi

echo "========================================"

