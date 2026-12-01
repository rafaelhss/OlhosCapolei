---
layout: post
title: "Boot no Hardware Real (EverDrive): Header LoROM e Rotina _RESET no ca65"
date: 2026-10-21
categories: snes 65816
---

A ROM de OlhosCapolei funcionava nos emuladores, mas travava em tela preta ao ser executada no hardware real via EverDrive. Além disso, o arquivo `InitSNES.s` possuía apenas subrotinas soltas de limpeza via DMA, sem um ponto de entrada oficial de inicialização (`_RESET`) ou cabeçalho da ROM.

Emuladores mascaram problemas inicializando a memória zerada e ignorando metadados ausentes, mas o SNES real sempre liga em Modo de Emulação (8-bit) e busca o vetor de RESET (`$00FFFC`) e o Header LoROM (`$00FFC0`) para mapear a memória. Sem desabilitar interrupções (`sei`), configurar a pilha (`txs`) e limpar o lixo elétrico da VRAM, CGRAM e OAM via DMA, o console trava no boot.

```65816
.proc _RESET
        sei                     ; Desabilita interrupções imediatamente (Crucial p/ EverDrive)
        clc
        xce                     ; Sai do Modo de Emulação e entra no Modo Nativo 65816
        rep     #$10            ; Índices X/Y em 16-bit
        sep     #$20            ; Acumulador A em 8-bit
        ldx     #$1FFF          ; Inicializa Stack Pointer
        txs
        ldx     #$0000          ; Zera Direct Page Register (instrução tcd no ca65)
        tcd
```

Consolidamos a rotina `.proc _RESET` e o Header LoROM diretamente no `InitSNES.s` usando `.org $7FC0` (mantendo a estrutura original do arquivo `.cfg` intacta), executamos as rotinas de limpeza via DMA (`ClearRegisters`, `ClearVRAM`, `ClearCGRAM`, `ClearOAMRAM`), ligamos a tela em `$2100` (`INIDISP`) e apontamos o vetor de RESET do `Vector.s` para `_RESET`, que por sua vez salta para `StartGame` no `Main.s`.

Regra de ouro: nunca confie apenas em emuladores para validar o boot; no ca65, use `tcd` para zerar o Direct Page e garanta que o `_RESET` higienize toda a memória via DMA antes de entrar no loop principal.