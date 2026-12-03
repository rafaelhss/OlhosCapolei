
---
layout: post
title: "Degradê Atmosférico e Sombra no Chão com Color Math e HDMA em COLDATA (\$2132)"
date: 2026-12-02
categories: snes 65816
---

Para aumentar a sensação de profundidade sem gastar tiles extras ou entradas de paleta, buscamos criar um escurecimento gradual no topo do céu e uma sombra progressiva na parte inferior da rua sem afetar os sprites dos personagens (`OBJ`).

O hardware do SNES permite subtrair uma cor fixa (`COLDATA` em `$2132`) de camadas selecionadas via Color Math (`CGSWSEL` em `$2130` e `CGADSUB` em `$2131`). Como cada canal de cor no SNES opera em 5 bits (32 níveis de brilho de `0` a `31`), saltos grandes de intensidade ou faixas muito largas criam bandas visíveis no degradê, exigindo variações suaves de 1 em 1 unidade na tabela estática da ROM.

```65816
        ; Habilita Color Math subtraindo COLDATA de Backdrop, BG2 e BG1 (preserva OBJ)
        sep #$20
        .a8
        lda #$02                ; Usa Fixed Color (COLDATA)
        sta CGSWSEL             ; $2130
        lda #$A3                ; Bit 7 = Subtrair | Bits 5,1,0 = Backdrop, BG2, BG1
        sta CGADSUB             ; $2131
```

Configuramos `CGSWSEL` e `CGADSUB` na inicialização de vídeo (`Init.s`) e criamos uma tabela estática `HDMA_Gradient_Table` na seção `RODATA`, acionada pelo Canal 6 de HDMA (`DMAP6 = \(00`, `BBAD6 = <COLDATA`) junto ao Canal 7 (`HDMAEN = \)C0`), reduzindo a intensidade no céu de `\(E0 \vert{} 8` até `\)E0 | 0` e aumentando a sombra na rua de `\(E0 \vert{} 0` até `\)E0 | 7`.

Resumo prático: ao usar `COLDATA` para gradientes contínuos, variar 1 unidade por passo atinge o limite físico de suavidade do DAC de 5 bits do SNES, e manter o bit 4 de `CGADSUB` zerado garante que os sprites permaneçam iluminados normalmente.

