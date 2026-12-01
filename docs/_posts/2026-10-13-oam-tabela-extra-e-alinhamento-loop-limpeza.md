---
layout: post
title: "OAM Mirror, Tabela Extra de 32 Bytes e Alinhamento de Loops de Limpeza"
date: 2026-10-13
categories: snes 65816
---

Após adicionar um quinto sprite manual (Tile `$04`) no `OAMMIRROR` para exibir o primeiro bloco do novo personagem ao lado do herói, o novo sprite não aparecia na tela e surgia no Sprite Viewer do Mesen travado nas coordenadas `X = -128` (`$80`) e `Y = 241` (`$F1`).

A OAM do SNES possui 544 bytes (`$0220`): os primeiros 512 bytes guardam 4 bytes por sprite (`X, Y, Tile, Atributos`), enquanto os últimos 32 bytes (`$20`) formam a tabela extra que guarda o 9º bit de posição X e o tamanho. Quando o `OBJLoop` preenche a tabela extra com `$5555`, ele ativa o 9º bit de X, fazendo o hardware interpretar o byte `$80` (+128) em complemento de dois como `-128` (`-256 + 128`). Como o `OAMLoop` anterior estava com apenas um `inx` em vez de dois durante gravações de 16 bits (`sta OAMMIRROR, X`), a contagem perdeu a paridade, estourou o limite de 512 bytes, deu a volta na memória e sobrescreveu o início da RAM. Os 4 primeiros sprites eram restaurados a cada frame pelo `HandleInput` no `GameLoop`, mas o 5º sprite permanecia corrompido.

```65816
        ; Após configurar o 5º sprite (bytes 16 a 19), protege o início:
        ldx #$0014              ; começa no byte 20 (Sprite 6)
        rep #$20                ; A em 16 bits
        lda #$f180              ; Y = 241 ($F1), X = -128 ($80 + 9º bit)
OAMLoop:
        sta OAMMIRROR, X
        inx                     ; duplo inx obrigatório para gravação de 16 bits
        inx
        cpx #(OAMMIRROR_SIZE - $20) ; para exatamente no byte 512 ($0200)
        bne OAMLoop
```

Para resolver o atropelamento de memória, garantimos a presença do duplo `inx` dentro do `OAMLoop` para manter o avanço par de 2 em 2 bytes até o limite fixo de 512 bytes (`OAMMIRROR_SIZE - \$20`), além de definir explicitamente o ponto de partida de `X` logo após os bytes ocupados pelos sprites ativos (`ldx #\$0014` para 5 sprites ou `ldx #\$0020` para 8 sprites).