---
layout: post
title: "Diagnosticando tela preta no EverDrive: Header corrompido e pilha suja"
date: 2026-10-21
categories: snes 65816
---

Embora a ROM compilada rodasse nos testes de desenvolvimento, ao carregá-la no hardware real via EverDrive o console exibia apenas uma tela preta. A tela de diagnóstico do cartucho mostrava informações incorretas sobre o arquivo: tamanho detectado como `8M` (quando a ROM tinha 128KB), modo de mapeamento `HI ROM` e nome do jogo preenchido com caracteres inválidos.

Enquanto emuladores toleram falhas estruturais, o console real e o EverDrive dependem estritamente dos metadados gravados no final da ROM (`$FFC0` a `$FFDF` no modo LoROM) e da inicialização limpa dos registradores no boot. O header desalinhado fez o cartucho configurar o hardware como HiROM em vez do mapa LoROM definido no `.cfg`, travando a busca pelos vetores de execução.

```65816
; Inicialização explícita do Data Bank no ResetHandler (Main.s)
sei
clc
xce
pea $0000
plb
plb
```

O plano de correção consolidado envolveu três ajustes críticos para o hardware real: alinhar o segmento de vetores/header no mapa LoROM (definindo modo LoROM `\$20`/`\(30` em `\)FFD5`, tamanho de 1Mbit/128KB como `\$07` em `\(FFD7` e os 21 bytes do nome em `\)FFC0`), inicializar o Data Bank Register (`B`) explicitamente no `ResetHandler` e remover os empilhamentos obsoletos (`phx`/`plx`) de joystick no `GameLoop` para manter a Stack limpa.

Sempre valide o alinhamento exato dos bytes do header interno da ROM e a limpeza da pilha antes de testar binários no console real.