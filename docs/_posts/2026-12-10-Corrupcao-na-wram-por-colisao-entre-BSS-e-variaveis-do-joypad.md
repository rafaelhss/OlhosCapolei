---
layout: post
title: "Investigação de Corrupção na WRAM: Colisão entre o Segmento BSS e Variáveis Fixas do Joypad"
date: 2026-12-10
tags: ["SNES", "65816", "ca65", "ld65", "MemoryMap", "WRAM", "SNESMOD", "Debugging"]
categories: snes 65816
---

## O Problema

Ao expandir a estrutura `MeleeCrabStruct` em apenas 1 byte (`Collectible_ID`), o sistema de áudio (SNESMOD / SPC700) passou a apresentar falhas intermitentes: os efeitos sonoros tocavam normalmente por seis vezes consecutivas e, na sétima tentativa (ao pressionar o botão **A**), o som silenciava completamente. Simultaneamente, pressionar o botão **A** fazia com que o personagem se deslocasse involuntariamente 1 pixel para a direita e 1 pixel para baixo.

## Diagnóstico e Causa Raiz

A análise do relatório de segmentos gerado pelo linker (`mapa.txt`) revelou que o aumento das estruturas no segmento `BSS` expandiu sua faixa de alocação até ultrapassar o endereço `$0300`:

* **`BSS` antes da expansão:** `$000100` a `$000317`
* **`BSS` após a expansão:** `$000100` a `$00031B`

O arquivo `MemoryMapWRAM.inc`, entretanto, reservava manualmente endereços fixos dentro da mesma página da WRAM para controle de velocidade, leitura de controles e espelho da OAM:

```ca65
HOR_SPEED   = $0300     ; Velocidade horizontal
VER_SPEED   = $0301     ; Velocidade vertical
JOYRAW1     = $0302     ; Leitura bruta do joypad 1
JOYTRIGGER1 = $0304     ; Borda de acionamento do joypad 1
JOYHELD1    = $0306     ; Botões mantidos pressionados
OAMMIRROR   = $0400     ; Espelho de 544 bytes da OAM ($0400-$061F)
```

Como o linker (`ld65`) não tem visibilidade sobre constantes definidas via `=` em arquivos `.inc`, ele alocou as últimas variáveis do segmento `BSS` — justamente o buffer circular de comandos do áudio (`spc_fifo` e estados do `Audio.s`) — exatamente sobre a região `$0300`–`$031B`.

Isso criou uma colisão bidirecional de memória na WRAM:

1. **Sobrescrita do Áudio pelo Joypad:** Cada leitura do controle gravava estados de botões em `$0302`–`$0306`, corrompendo os bytes da fila FIFO do SNESMOD. Ao atingir o sétimo comando, o índice de leitura/escrita da fila (`spc_fread` / `spc_fwrite`) alcançava a área sobrescrita, enviando dados inválidos às portas `$2140`–`$2143` e travando a comunicação com o SPC700.
2. **Sobrescrita do Movimento pelo Áudio:** Quando as rotinas de áudio atualizavam seus contadores internos posicionados em `$0300`–`$0301`, acabavam alterando diretamente os valores de `HOR_SPEED` e `VER_SPEED`, deslocando o personagem em 1 pixel.

## Solução Aplicada

Para eliminar definitivamente a sobreposição entre símbolos alocados automaticamente pelo linker e endereços fixos da WRAM, o bloco de memória `GAMERAM` foi realocado no `MemoryMap.cfg` para iniciar em **`$0620`** — imediatamente após o término do `OAMMIRROR` (`$0400` + `544` bytes = `$0620`) e com espaço contínuo livre até o topo da pilha (`$1FFF`):

```ld65
MEMORY {
    WRAMPAGE: start = $000000, size = $0000E0, type = rw;
    ZEROPAGE: start = $0000E0, size = $000020, type = rw;
    GAMERAM:  start = $000620, size = $0019E0, type = rw;
    ...
}

SEGMENTS {
    ZEROPAGE:  load = ZEROPAGE, type = zp;
    BSS:       load = GAMERAM,  type = bss, align = $40;
    ...
}
```

### Detalhes Técnicos da Correção

* **Isolamento da WRAM Baixa:** A faixa `\$0300`–`\$061F` permaneceu exclusiva para as variáveis fixas de controle (`\$0300`–`\$0307`) e o espelho de sprites (`OAMMIRROR` em `\$0400`–`\$061F`).
* **Expansão Segura de Structs:** Com `GAMERAM` iniciando em `\$0620` (`size = \$19E0`, totalizando 6.624 bytes), estruturas como `MeleeCrabStruct`, `BigHeroStruct` e `SpecialItemStruct` podem ser expandidas livremente sem risco de invadir áreas reservadas.
* **Alinhamento da Fila FIFO (`align = \$40`):** A diretiva `.align 64` no `spc-ca65.s` combinada com `align = \$40` no segmento `BSS` do `MemoryMap.cfg` garante que os 48 bytes de `spc_fifo` nunca cruzem fronteiras de página de 256 bytes, complementado pela limpeza explícita do acumulador (`lda #0 : xba`) antes da indexação em 16 bits (`tax`) nas rotinas `QueueMessage` e `spcProcessMessages`.

