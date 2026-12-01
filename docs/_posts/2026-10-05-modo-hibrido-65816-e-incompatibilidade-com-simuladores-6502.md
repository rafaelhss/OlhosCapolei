---
layout: post
title: "Configuração híbrida (8/16 bits) do 65816 e erro de sintaxe em simuladores 6502"
date: 2026-10-05
categories: snes 65816
---

Ao testar trechos iniciais do tutorial em um simulador web (Easy 6502), o montador travou acusando `Syntax error` nas instruções `xce` e `ldx #$1fff`. Também analisamos o papel das instruções `rep #$10` e `sep #$20` na rotina de inicialização.

O simulador utilizado emula exclusivamente o processador MOS 6502 de 8 bits (usado no NES), que não possui a instrução `xce` (troca para modo nativo) e limita os registradores de índice a valores máximos de 8 bits (`#$ff`). O SNES utiliza o processador 65816, que permite alternar dinamicamente o tamanho dos registradores: `rep #$10` limpa a Flag X colocando os índices X e Y em 16 bits (até `$FFFF`) para contar memória, enquanto `sep #$20` liga a Flag M mantendo o Acumulador A em 8 bits para não atropelar portas de hardware ao gravar dados.

```65816
.cpu "65816"    ; Diretiva obrigatória no ca65 para habilitar instruções do SNES
clc
xce             ; Entra no modo nativo do 65816
rep #$10        ; Registradores X e Y em 16 bits (ponteiros e loops longos)
sep #$20        ; Acumulador A em 8 bits (precisão para portas da PPU)
ldx #$1fff      ; Agora aceita valores de 16 bits sem erro de sintaxe
```

Abandonamos o simulador web de 6502 e consolidamos o fluxo de compilação local utilizando o montador `ca65` com a diretiva `.cpu "65816"`, garantindo suporte completo aos registradores expandidos do console.