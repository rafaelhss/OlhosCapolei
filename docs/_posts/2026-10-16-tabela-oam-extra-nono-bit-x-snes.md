---
layout: post
title: "Entendendo a Tabela OAM Extra e o 9o Bit de Posição X no SNES"
date: 2026-10-16
categories: snes 65816
---

Ao adicionar novos sprites manualmente na inicialização (`Init.s`), os novos personagens apareciam como "Offscreen" no Sprite Viewer do emulador, mesmo com coordenadas X e Y teoricamente visíveis na tela (como `128, 128`). Enquanto o herói principal aparecia normalmente, qualquer sprite adicionado a partir do índice 4 ficava invisível.

O problema ocorre devido à arquitetura da OAM no SNES, que possui 544 bytes (`$0220`) divididos em 512 bytes (`$0200`) para a tabela principal (4 bytes por sprite) e 32 bytes (`$20`) para a Tabela OAM Extra (High OAM). Como o eixo X principal tem apenas 8 bits (0 a 255), o 9º bit fica armazenado na tabela extra, onde cada byte guarda 2 bits (tamanho e 9º bit do X) para 4 sprites simultaneamente. O loop original preenchia toda a tabela extra com `$5555` (`%01010101`), ativando o 9º bit de X para todos os sprites e jogando-os para coordenadas negativas. Em seguida, o código limpava manualmente apenas o byte `$0200` (sprites 0 a 3 do herói), deixando o byte `$0201` (sprites 4 a 7) com o bit ativado.

```65816
        rep #$20                            ; Acumulador A em 16-bit
        lda #$0000                          ; Zera o 9º bit do X e define tamanho pequeno para todos
OBJLoop:
        sta OAMMIRROR, X                    ; Preenche os 32 bytes finais da High OAM
        inx
        inx
        cpx #OAMMIRROR_SIZE                 ; Vai até o limite de 544 bytes ($0220)
        bne OBJLoop
```

Para resolver o sumiço dos novos sprites sem depender de correções manuais byte a byte (que também sofriam com o incremento duplo de `inx` no modo `.i16`), alteramos o valor padrão do `OBJLoop` de `#$5555` para `#$0000`. Dessa forma, nenhum sprite tem o 9º bit horizontal ativado por padrão, eliminando o deslocamento negativo acidental.

**Regra de ouro:** No SNES, o eixo Y não precisa de 9º bit porque 256 valores bastam para esconder sprites abaixo da linha 224 (`$f1` / 241), mas o eixo X exige atenção redobrada aos 32 bytes finais da OAM (`OAMMIRROR_SIZE - $20`).