---
layout: post
title: "Separação Entre ROM0 e ROM1 no Mapeamento LoROM do SNES"
date: 2026-12-05
categories: snes 65816
---

Com o crescimento do projeto em mapeamento LoROM (bancos sequenciais de 32 KB), manter código executável (`CODE`), tabelas (`RODATA`) e gráficos (`SPRITEDATA`, ocupando 16.418 bytes) juntos no `ROM0` (`$00:8000`–`$00:FFFF`) deixou apenas 4 bytes livres antes do `HEADER` em `$00:FFC0`, provocando erros de estouro de memória no linker `ld65`.

Na arquitetura do Super Nintendo com processador 65816, o `ROM0` (Banco `$00`) é o único banco obrigatório para o hardware: ele precisa conter obrigatoriamente o `HEADER` interno (`$00:FFC0`–`$00:FFDF`), os vetores de interrupção e Reset (`$00:FFE4`–`$00:FFFF`), além de compartilhar o espaço inferior (`$0000`–`$7FFF`) com a Zero Page, Stack, Work RAM e registradores de PPU/DMA. Já o `ROM1` (Banco `$01`, `$01:8000`–`$01:FFFF`) oferece 32 KB totalmente livres, sem cabeçalho nem vetores no final.

```65816
; MemoryMap.cfg - Redirecionando os gráficos para o banco ROM1:
; CODE:       load = ROM0, type = ro;
; RODATA:     load = ROM0, type = ro;
; SPRITEDATA: load = ROM1, type = ro;
; HEADER:     load = ROM0, start = \$00ffc0, type = ro;
```

Separamos a arquitetura apontando o segmento `SPRITEDATA` para `load = ROM1` no `MemoryMap.cfg`, liberando 16 KB imediatos no `ROM0` para lógica e rotinas críticas, enquanto o controlador de DMA do SNES lê os tiles diretamente do banco `$01` via endereçamento de 24 bits (registrador de banco `$43x4` e operador `^` do `ca65`). Também estruturamos a auditoria no `buildCapolei.sh` lendo o `build/mapa.txt` para monitorar a ocupação percentual de cada banco separadamente.

```65816
; ANTES (SPRITEDATA no ROM0, banco fixo em \$00):
    ldx #.loword(SpriteTiles)
    stx \$4302               ; Endereço Low/High (16 bits)
    lda #\$00                ; Banco hardcoded \$00 (ROM0)
    sta \$4304               ; Registrador de banco do canal 0 de DMA

; DEPOIS (SPRITEDATA no ROM1, banco dinâmico via operador '^' do ca65):
    ldx #.loword(SpriteTiles)
    stx \$4302               ; Endereço Low/High (16 bits)
    lda #^SpriteTiles       ; Extrai automaticamente o byte de banco (\$01)
    sta \$4304               ; Registrador de banco do canal 0 de DMA
```

Deixar boot, vetores, `HEADER` e o loop principal no `ROM0` enquanto dados pesados como `SPRITEDATA` são isolados no `ROM1` evita gargalos de espaço e aproveita o barramento de 24 bits do 65816 de forma escalável.
===NOVO_POST===

