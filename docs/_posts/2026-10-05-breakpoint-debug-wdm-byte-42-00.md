---
layout: post
title: "Uso de .byte $42, $00 (Instrução WDM) como Breakpoint em Emuladores de SNES"
date: 2026-10-05
categories: snes 65816
---

Ao final da rotina de inicialização e transferência das paletas para a CGRAM, encontrou-se a diretiva `.byte $42, $00` inserida diretamente no fluxo do código executável, levantando a dúvida sobre sua função no programa.

Na arquitetura 65816, o opcode `$42` seguido de um byte de operando (neste caso, `$00`) corresponde à instrução `WDM` (iniciais de William D. Mensch). No hardware real do Super Nintendo, essa instrução de 2 bytes é reservada e funciona apenas como um `NOP` sem efeito prático. Contudo, emuladores voltados para desenvolvimento interceptam o opcode `$42` como um gatilho de parada imediata (breakpoint).

```65816
        cpx #\$20                ; Fim da transferência da CGRAM
        bcc CGRAMLoop

        .byte \$42, \$00          ; Instrução WDM (\$42) + operando (\$00): pausa o emulador
```

A diretiva atua como um ponto de parada embutido no código-fonte, permitindo que o emulador pause a execução logo após o carregamento dos sprites e das cores para que o estado da VRAM e da CGRAM seja inspecionado antes de o programa prosseguir.