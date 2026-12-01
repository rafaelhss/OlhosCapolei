---
layout: post
title: "Automacao de Deploy com Nome Limpo para Web no Script de Build"
date: 2026-11-04
categories: snes 65816
---

Precisávamos que o script `buildCapolei.sh`, além de compilar o projeto via CMake e enviar a ROM temporalizada para o SD Card do Everdrive, também publicasse uma cópia na pasta `site/roms` sem o sufixo de hora e minuto no nome do arquivo.

O pipeline original gerava apenas o artefato dentro de `build/` e copiava com timestamp (`OlhosCapolei_HHMM.smc`) para a mídia removível, exigindo cópia e renomeação manual para atualizar a versão servida pelo site.

```bash
TARGET_SITE_DIR="site/roms"
if [ -f "build/OlhosCapolei.smc" ]; then
    mkdir -p "$TARGET_SITE_DIR"
    cp build/OlhosCapolei.smc "$TARGET_SITE_DIR/OlhosCapolei.smc"
fi
```

Atualizamos o `buildCapolei.sh` para criar automaticamente o diretório `site/roms` com `mkdir -p` e copiar `build/OlhosCapolei.smc` diretamente com o nome fixo `OlhosCapolei.smc`, mantendo o timestamp apenas na cópia destinada ao Everdrive.