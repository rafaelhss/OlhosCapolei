---
layout: post
title: "Erro de caractere inválido (0xE2 0x80 0x9C) no .include do ca65"
date: 2026-10-12
categories: snes 65816
---

Durante a refatoração modular do projeto para incluir o arquivo de definições de assets no código principal (`src/JoypadSprite.s`), a compilação via CMake falhou na linha 71. O montador `ca65` interrompeu o build emitindo uma sequência de erros de entrada inválida (`Invalid input character: 0xE2`, `0x80`, `0x9C`, `0x9D`), além de acusar falta de constante de string (`String constant expected`) e não reconhecer o comando `.INC`.

A causa raiz foi a presença de "aspas inteligentes" (curvas/tipográficas, como `“` e `”`) copiadas diretamente do navegador/tutorial para o código-fonte. No padrão UTF-8, essas aspas curvas ocupam múltiplos bytes (`0xE2 0x80 0x9C` e `0xE2 0x80 0x9D`), os quais não são reconhecidos pelo analisador léxico do montador `ca65` como delimitadores válidos de string. Como consequência, o montador falhou ao interpretar a diretiva `.include` e o nome do arquivo.

```65816
; Incorreto (aspas curvas/tipográficas UTF-8):
; .include “Assets.inc”

; Correto (aspas retas padrão ASCII):
.include "Assets.inc"
```

Para resolver o problema, abrimos o arquivo `src/JoypadSprite.s` na linha 71 e substituímos as aspas tipográficas por aspas retas padrão do teclado (`"`), garantindo também o uso da diretiva `.include` em letras minúsculas.

Regra de ouro: ao copiar trechos de código Assembly de blogs ou PDFs, sempre revise os delimitadores de texto para garantir que aspas curvas de formatação não quebrem a sintaxe do compilador.