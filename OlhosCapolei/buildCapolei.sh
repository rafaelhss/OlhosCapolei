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
if [ -f "build/mapa.txt" ]; then
    echo "📊 Resumo de Ocupação de Memória:"
    grep -A 12 "Segment list:" build/mapa.txt
fi
# ----------------------------------------

echo "========================================"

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

