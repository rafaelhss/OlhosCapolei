---
layout: post
title: "Por que a CGRAM exige duas escritas seguidas no mesmo registrador CGDATA ($2122)"
date: 2026-10-05
categories: snes 65816
---

Ao analisar o loop de carregamento de cores (`CGRAMLoop`), surgiu a questão sobre o motivo de não ser possível transferir a paleta em uma única escrita por iteração, já que a CGRAM possui apenas o registrador `CGDATA` (`$2122`) em vez de registradores separados para byte baixo e alto como ocorre na VRAM.

As cores do SNES utilizam o formato BGR555 de 15 bits, o que ultrapassa a capacidade de 8 bits de uma única transferência do registrador `CGDATA`. Para resolver isso com apenas um endereço mapeado em memória, o hardware do SNES implementa um mecanismo interno de alternância (flip-flop) em `$2122`: a primeira escrita armazena o byte baixo em um buffer interno, e a segunda escrita recebe o byte alto, consolida a cor completa na CGRAM e avança automaticamente para o próximo índice da paleta.

```65816
CGRAMLoop:
        lda ColorData, X        ; Lê o byte baixo da cor
        sta CGDATA              ; 1ª escrita em \$2122 (armazena no buffer interno)
        inx                     ; Avança o índice de leitura
        lda ColorData, X        ; Lê o byte alto da cor
        sta CGDATA              ; 2ª escrita em \$2122 (grava a cor e avança a CGRAM)
        inx                     ; Avança o índice de leitura
        cpx #\$20                ; Verifica se todos os 32 bytes (\$20) foram enviados
        bcc CGRAMLoop           ; Continua até transferir as 16 cores
```

A rotina mantém duas leituras e duas escritas consecutivas em `CGDATA` por ciclo do loop, garantindo que cada par de bytes forme uma cor íntegra antes de o ponteiro interno da paleta avançar.

Regra de ouro: fazer apenas uma escrita por ciclo em `CGDATA` dessincroniza o flip-flop interno do hardware, misturando os bytes baixos e altos de cores adjacentes e destruindo a paleta na tela.