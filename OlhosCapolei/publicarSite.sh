#!/bin/bash

set -e

# =============================================================================
# CONFIGURAÇÕES DE CAMINHOS (Relativos à localização do script)
# =============================================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

BUILD_ROM="$SCRIPT_DIR/build/OlhosCapolei.smc"
DOCS_DIR="$PROJECT_DIR/docs"
TARGET_SITE_DIR="$DOCS_DIR/roms"
SITE_IMG_DIR="$DOCS_DIR/img"
YML_FILE="$DOCS_DIR/_data/builds.yml"
SCREENSHOTS_DIR="/home/rafa/Pictures/Screenshots"
SCREENCASTS_DIR="/home/rafa/Videos/Screencasts"

echo "========================================"
echo "🌐 Publicando nova build no GitHub Pages"
echo "📂 Pasta do site: $DOCS_DIR"
echo "========================================"

# 1. Verifica se existe uma ROM compilada
if [ ! -f "$BUILD_ROM" ]; then
    echo "❌ Erro: '$BUILD_ROM' não encontrado. Rode ./buildCapolei.sh antes!"
    exit 1
fi

if [ ! -f "$YML_FILE" ]; then
    echo "❌ Erro: Arquivo '$YML_FILE' não encontrado."
    exit 1
fi

# 2. Define o comentário da build (via argumento ou prompt interativo)
COMMENT="$1"
if [ -z "$COMMENT" ]; then
    DEFAULT_MSG=$(git -C "$PROJECT_DIR" log -1 --pretty=%s 2>/dev/null || echo "")
    echo "💬 Digite a descrição desta versão para o site"
    read -p "   [Enter para usar: '$DEFAULT_MSG']: " USER_INPUT
    COMMENT="${USER_INPUT:-$DEFAULT_MSG}"
fi

if [ -z "$COMMENT" ]; then
    echo "❌ Operação cancelada: a descrição não pode ficar vazia."
    exit 1
fi

# 3. Gera nomes e datas atuais
TIMESTAMP=$(date +"%d%m%y%H%M")
ROM_NAME="capolei${TIMESTAMP}.smc"
DATA_ATUAL=$(date +"%d-%m-%Y %H:%M")

# 4. Executa a lógica de vídeo/screenshot e atualização do builds.yml
BUILD_ROM="$BUILD_ROM" \
ROM_NAME="$ROM_NAME" \
DATA_STR="$DATA_ATUAL" \
COMMENT="$COMMENT" \
YML_PATH="$YML_FILE" \
ROMS_DIR="$TARGET_SITE_DIR" \
SITE_IMG_DIR="$SITE_IMG_DIR" \
SCREENSHOTS_DIR="$SCREENSHOTS_DIR" \
SCREENCASTS_DIR="$SCREENCASTS_DIR" \
python3 - << 'EOF'
import os
import re
import glob
import time
import shutil
import subprocess

build_rom = os.environ["BUILD_ROM"]
rom_name = os.environ["ROM_NAME"]
data_str = os.environ["DATA_STR"]
comment = os.environ["COMMENT"].strip()
yml_path = os.environ["YML_PATH"]
roms_dir = os.environ["ROMS_DIR"]
site_img_dir = os.environ["SITE_IMG_DIR"]
screenshots_dir = os.environ["SCREENSHOTS_DIR"]
screencasts_dir = os.environ["SCREENCASTS_DIR"]

with open(yml_path, "r", encoding="utf-8") as f:
    yml_content = f.read()

# Descobre o maior número de thumb existente (considera .png e .gif)
thumb_nums = [int(n) for n in re.findall(r'thumb(\d+)\.(?:png|gif)', yml_content)]
next_num = (max(thumb_nums) + 1) if thumb_nums else 1

os.makedirs(site_img_dir, exist_ok=True)
now = time.time()

# 1. Busca vídeo recente (< 5 minutos) em Videos/Screencasts
recent_video = None
if os.path.isdir(screencasts_dir):
    videos = []
    for ext in ("*.webm", "*.mp4", "*.mkv"):
        for p in glob.glob(os.path.join(screencasts_dir, ext)):
            if os.path.isfile(p):
                videos.append((os.path.getmtime(p), p))
    if videos:
        videos.sort(key=lambda item: item[0], reverse=True)
        newest_vid_mtime, newest_vid_path = videos[0]
        if (now - newest_vid_mtime) <= 300:  # 5 minutos = 300 segundos
            recent_video = newest_vid_path

if recent_video:
    target_thumb = f"thumb{next_num}.gif"
    dest_img_path = os.path.join(site_img_dir, target_thumb)
    print(f"🎬 Vídeo recente encontrado: '{os.path.basename(recent_video)}'")
    print("⏳ Convertendo para GIF...")

    # flags=neighbor mantém pixels nítidos (ideal para SNES); fps=15 e largura 512px mantêm o arquivo leve
    vf_filter = "fps=15,scale=512:-1:flags=neighbor,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse"
    cmd = [
        "ffmpeg", "-y", "-loglevel", "error",
        "-i", recent_video,
        "-vf", vf_filter,
        dest_img_path
    ]
    try:
        subprocess.run(cmd, check=True)
        print(f"🎞️  GIF salvo como 'docs/img/{target_thumb}'")
    except FileNotFoundError:
        print("❌ Erro: 'ffmpeg' não encontrado. Instale com: sudo apt install ffmpeg")
        exit(1)
    except subprocess.CalledProcessError:
        print("❌ Erro ao converter o vídeo com ffmpeg.")
        exit(1)
else:
    # 2. Fallback: busca screenshot .png mais recente
    target_thumb = f"thumb{next_num}.png"
    dest_img_path = os.path.join(site_img_dir, target_thumb)

    if not os.path.isdir(screenshots_dir):
        print(f"❌ Pasta de screenshots não encontrada: {screenshots_dir}")
        exit(1)

    pngs = [
        (os.path.getmtime(p), p)
        for p in glob.glob(os.path.join(screenshots_dir, "*.png"))
        if os.path.isfile(p)
    ]

    if not pngs:
        print(f"❌ Nenhum vídeo (<5 min) em {screencasts_dir} nem .png em {screenshots_dir}.")
        exit(1)

    pngs.sort(key=lambda item: item[0], reverse=True)
    newest_mtime, newest_path = pngs[0]
    mins_ago = int((now - newest_mtime) / 60)

    if mins_ago > 5:
        print(f"⚠️  Nenhum vídeo novo (<5 min) e o print mais recente ('{os.path.basename(newest_path)}') foi tirado há {mins_ago} minutos.")
        ans = input("   Deseja usar esse mesmo print? [s/N]: ").strip().lower()
        if ans != "s":
            print("👉 Grave um vídeo ou tire um print agora e rode ./publicarSite.sh novamente.")
            exit(1)

    shutil.copy2(newest_path, dest_img_path)
    print(f"📸 Print '{os.path.basename(newest_path)}' salvo como 'docs/img/{target_thumb}'")

# Copia a ROM compilada para docs/roms
os.makedirs(roms_dir, exist_ok=True)
dest_rom_path = os.path.join(roms_dir, rom_name)
shutil.copy2(build_rom, dest_rom_path)
print(f"📦 ROM copiada para 'docs/roms/{rom_name}'")

# Escapa aspas duplas no comentário para não quebrar o YAML
safe_comment = comment.replace('"', '\\"')

new_entry = (
    f'- thumb: img/{target_thumb}\n'
    f'  comment: "{safe_comment}"\n'
    f'  date: "{data_str}"\n'
    f'  rom: "{rom_name}"\n\n'
)

with open(yml_path, "w", encoding="utf-8") as f:
    f.write(new_entry + yml_content.lstrip())

print(f"✅ 'docs/_data/builds.yml' atualizado com sucesso!")
EOF

echo "========================================"
echo "🚀 Pronto! Agora basta fazer git add / commit / push da pasta docs/."
echo "========================================"

