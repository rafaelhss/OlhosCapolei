---
layout: post
title: "Configurando sprites 16x16 nativos e corrigindo bugs de escrita na OAM"
date: 2026-10-05
categories: snes 65816
---

Ao tentar exibir um sprite de 16x16 pixels usando o modo nativo via `OBJSEL` (`$2101`), o console inicialmente desenhou apenas um bloco de 8x8. Após tentar configurar a tabela secundária, o sprite foi parar no canto superior esquerdo da tela e ficou esticado em uma tira horizontal de 8x32.

Na arquitetura do SNES, escrever em registradores é acionar alavancas físicas que avançam ponteiros internos automaticamente. Ao setar `OAMADDH = $01` para gravar o tamanho grande (`#$02`) na tabela secundária e não resetar o ponteiro antes de enviar as coordenadas X e Y, os dados de posição atropelaram a tabela secundária, deixando o Sprite 0 preso em `(0,0)`. Além disso, no modo 16x16 nativo, a PPU busca os tiles inferiores pulando uma linha da VRAM (Tiles 0, 1, 16 e 17), e não em sequência linear.

```65816
lda #$00
sta $2102       ; OAMADDL
lda #$01
sta $2103       ; OAMADDH -> Aponta para a Tabela Secundária
lda #$02        ; Ativa tamanho GRANDE (16x16) para o Sprite 0
sta $2104       ; OAMDATA

stz $2102       ; Reseta o trilho/ponteiro de volta para a Tabela Principal
stz $2103       ; Sem isso, as próximas escritas continuam na secundária
```

Corrigimos o fluxo configurando primeiro a tabela secundária, resetando `OAMADDL` e `OAMADDH` para zero logo em seguida, e só então enviando os 4 bytes de posição e atributos do Sprite 0.

Regra de ouro: nunca encare registradores de hardware do SNES como variáveis comuns; cada gravação move ponteiros físicos internos e exige o reset explícito do endereço antes de mudar de tabela.