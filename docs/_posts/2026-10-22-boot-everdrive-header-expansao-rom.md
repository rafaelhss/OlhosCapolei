---
layout: post
title: "Fazendo a ROM rodar no Everdrive: Header, Vetores e Expansão para 512KB"
date: 2026-10-22
categories: snes 65816
---

Ao testar o projeto no console real via Everdrive, o jogo apresentava tela preta logo após o carregamento ou dava boot em restos de outra ROM comercial (como *Chrono Trigger*) que estava na memória flash do cartucho, além de o menu detectar o mapeamento incorretamente como HiROM.

No hardware real do SNES, o processador inicia em Modo de Emulação (6502) lendo o vetor de RESET estritamente no endereço `$00FFFC` e os metadados do cartucho em `$00FFC0`. Além disso, ROMs muito pequenas (128KB) deixam blocos superiores da flash do Everdrive sujos com jogos anteriores e, sem um checksum complementar válido cuja soma resulte em `$FFFF`, o firmware do flashcart pode interpretar o mapa de memória de forma ambígua.

```65816
.segment "HEADER"
.byte "OLHOS CAPOLEI        " ; 21 bytes exatos em $00FFC0
.byte $20, $00, $09, $00, $01, $33, $00 ; LoROM, 4Mbit (512KB), NTSC
.word $5A5A, $A5A5            ; Complemento e Checksum (soma = $FFFF)

.segment "VECTOR"
; ... (vetores nativos em $FFE4) ...
.addr ResetHandler            ; $FFFC: Vetor de RESET em modo emulação
```

Para resolver o problema, reservamos os segmentos `HEADER` (`$00FFC0`) e `VECTOR` (`$00FFE4`) no linker (`ca65.cfg`), preenchemos os vetores corretamente no `Vector.s` (incluindo uma rotina `IRQHandler` segura com `rti`) e expandimos o tamanho da ROM para 512KB (`$80000` bytes preenchidos com `$FF` e metadado `$09`), limpando a cache de gravação do flashcart e travando a detecção em LoROM.

Sempre preencha a ROM para no mínimo 512KB e forneça um checksum matematicamente válido (`Complemento + Checksum = $FFFF`) ao testar no Everdrive para evitar leitura residual da flash.