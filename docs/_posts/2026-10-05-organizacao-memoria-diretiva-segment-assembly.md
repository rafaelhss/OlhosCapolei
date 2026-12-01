---
layout: post
title: "Organização de Memória e Mapeamento com a Diretiva .segment"
date: 2026-10-05
categories: snes 65816
---

Durante a estruturação do código-fonte em Assembly, surgiu a necessidade de compreender como diretivas como `.segment "CODE"` e `.segment "SPRITEDATA"` gerenciam a alocação física das instruções e dos dados gráficos, além da possibilidade de definir rótulos customizados para novas seções do projeto.

Na arquitetura de montagem baseada em *linker* (como no fluxo do montador `ca65`/`cc65`), o código não é jogado de forma linear e cega na ROM ou RAM. A diretiva `.segment` atua como uma etiqueta lógica que instrui o montador a agrupar blocos específicos — separando instruções executáveis (`"CODE"`) de tabelas de propriedades gráficas como posição e tiles (`"SPRITEDATA"`). O nome passado entre aspas é livre, mas possui dependência estrita e *case-sensitive* com o mapa de memória definido no arquivo de configuração do linker (`.cfg`).

```65816
; No código Assembly (.asm):
.segment "SPRITEDATA"
Jogador_Y:      .byte $70   ; Posição vertical do sprite
Jogador_Tile:   .byte $01   ; Índice do tile gráfico

.segment "CODE"
MoverJogador:
    inc Jogador_X           ; Instrução executável manipulando o dado
    rts
```

Para resolver a customização e evitar erros de compilação por segmentos não reconhecidos, o fluxo exige declarar o nome escolhido no arquivo `.asm` e registrá-lo obrigatoriamente dentro do bloco `SEGMENTS` no arquivo `.cfg`, vinculando-o a uma região física declarada em `MEMORY` (como `ROM` ou uma página específica de `RAM`).

Regra de ouro: você pode nomear seus segmentos como quiser usando letras, números e *underlines*, desde que o nome exato (respeitando maiúsculas e minúsculas) esteja mapeado no arquivo `.cfg` do linker.