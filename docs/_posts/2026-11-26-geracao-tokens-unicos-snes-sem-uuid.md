---
layout: post
title: "Geração de Identificadores Únicos e Anti-Cópia de URL no SNES"
date: 2026-11-26
categories: snes 65816
---

Para subir pontuações via QR Code gerado pelo próprio jogo, surgiu a necessidade de identificar a origem da partida e impedir que jogadores simplesmente copiassem e compartilhassem a URL gerada entre amigos.

O hardware do SNES não possui nenhum número de série único (UUID) gravado em chip. Contudo, é possível gerar entropia real combinando os contadores de varredura do feixe do PPU (`\$2137` para travar o latch, seguido da leitura de `\$213C` e `\(213D`), o `FrameCounter` e o histórico de inputs da partida (`JOY1`), além de assinar os parâmetros com telemetria da run (tempo, abates, dano) para validação no backend.  Duas estratégias foram consolidadas: com SRAM habilitada no header da ROM (`\)FFD8`), grava-se um `Console_ID` persistente no primeiro boot somado a um contador incremental de partidas (`Run_Count`); sem SRAM, gera-se um `Run_Token` efêmero na WRAM ao fim da partida para ser queimado como token de uso único pelo servidor.