---
layout: post
title: "Substituindo o xkas legado pelo Asar compilado nativamente no Ubuntu"
date: 2026-10-02
categories: snes 65816
---

Ao tentar montar um código Assembly 65816 (`main.asm`) em uma ROM de Super Nintendo (`jogo.smc`) utilizando o assembler clássico `xkas.exe` (v0.06) via Wine no Ubuntu, o processo falhava imediatamente com erros de arquivo não encontrado (`error: [main.asm] not found`) seguidos de falhas de segmentação e exceções de parâmetro inválido (`0xc0000417`).

A causa raiz do problema reside na incompatibilidade do executável legado de 32 bits do xkas com a camada de tradução de caminhos e espaços em diretórios do Wine moderno no Linux, resultando em corrupção de memória ao tentar resolver os ponteiros dos arquivos de entrada e saída.

```bash
# Compilação nativa do Asar a partir do código-fonte
git clone https://github.com
cd asar
cmake src/
make
cp asar/bin/asar ../asar
```

Para resolver o impasse definitivamente, substituímos o `xkas.exe` pelo **Asar** (seu sucessor moderno com suporte à sintaxe legada), clonando o repositório oficial e compilando o binário nativo diretamente no Ubuntu via `cmake` e `make`. Com o executável gerado, a montagem do patch passou a rodar de forma nativa sem depender de camadas de compatibilidade.

Regra de ouro: em ambientes Linux, evite emular assemblers antigos de SNES via Wine; utilize o Asar compilado nativamente para garantir estabilidade na leitura de caminhos e retrocompatibilidade com códigos feitos para xkas.