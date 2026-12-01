---
layout: post
title: "Evitando tela preta no console real: Modo Decimal, Interrupções e Loops de OAM"
date: 2026-10-22
categories: snes 65816
---

Mesmo após o Everdrive reconhecer o cabeçalho do jogo, o console travava em tela preta durante o boot ou ao adicionar rotinas de limpeza da `OAMMIRROR` na inicialização, algo que passava despercebido em emuladores mais permissivos.

No hardware real do SNES, o estado inicial dos flags da CPU e registradores da PPU é imprevisível: o modo decimal pode iniciar ativado (quebrando cálculos de endereço), e chamar a instrução `wai` no `GameLoop` sem habilitar as interrupções na CPU (`cli`) e no `NMITIMEN` faz o processador dormir eternamente. Além disso, loops de 512 bytes usando o registrador `X` entram em loop infinito se `X` não estiver explicitamente forçado em 16-bit (`rep #$10`).

```65816
.proc ResetHandler
        sei                     ; Desabilita interrupções durante o setup
        cld                     ; Desativa modo decimal binário
        clc
        xce                     ; Muda para modo nativo 65816
        rep #$10                ; Força índices X e Y em 16-bit
        sep #$20                ; Força acumulador A em 8-bit
        ; ... (rotinas de limpeza e InitDemo) ...
        lda #$81                ; Habilita NMI + Auto-polling de controle
        sta NMITIMEN
        cli                     ; Libera interrupções na CPU
        jmp GameLoop
.endproc
```

Adicionamos `cld` e um salto de alinhamento de banco no `ResetHandler`, forçamos `rep #$10` antes dos loops de limpeza de 544 bytes da OAM (jogando o eixo Y dos sprites inativos para `$E0`), e garantimos a ativação de `NMITIMEN` e `cli` antes de entrar no `GameLoop`.

No hardware real, nunca confie no estado padrão dos flags da CPU no boot: sempre execute `cld`, garanta a largura dos registradores antes de qualquer loop e habilite `cli` antes de usar `wai`.