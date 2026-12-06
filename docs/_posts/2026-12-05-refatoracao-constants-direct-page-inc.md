---
layout: post
title: "Refatoração do GameConstants.inc e Isolamento da Direct Page"
date: 2026-12-05
categories: snes 65816
---

O arquivo `GameConstants.inc` misturava constantes imutáveis de hardware e regras do jogo (como estados de entidades, limites da rua e IDs de armas) com endereços de variáveis voláteis da Direct Page definidos manualmente com valores hexadecimais fixos (`$00` a `$47`). Essa definição manual gerou lacunas sem documentação e uma colisão direta de memória onde `DP_TEMP_10` e `Temp_Calc_1` apontavam ambos para o endereço `$3C`.

Na arquitetura 65816, a Direct Page (`$0000-$00FF`) funciona como um banco rápido de registradores virtuais compartilhado entre todos os módulos do jogo. Quando os endereços são atribuídos manualmente em constantes soltas sem controle de tamanho (`.byte`, `.word`, `.faraddr`), a adição ou expansão de variáveis de 16 ou 24 bits facilmente invade o endereço da variável seguinte, causando corrupção silenciosa de ponteiros e cálculos de IA.

```65816
.struct DirectPageMap
    TEMP_00         .byte       ; \$00
    TEMP_01         .byte       ; \$01
    TEMP_10         .word       ; \$3A-\$3B
    CALC_1          .word       ; \$3C-\$3D (isolado automaticamente de TEMP_10)
    VADER_LAYOUT_PTR .faraddr   ; Reserva exatos 3 bytes para ponteiro 24-bit
.endstruct

DP_TEMP_00  = DirectPageMap::TEMP_00
Temp_Calc_1 = DirectPageMap::CALC_1
```

Extraímos todas as definições de Direct Page do `GameConstants.inc` para um cabeçalho dedicado (`DirectPage.inc`) estruturado como `.struct DirectPageMap`, mantendo apenas `.include "DirectPage.inc"` no `GameConstants.inc` e preservando todos os aliases (`DP_TEMP_00`, `Temp_Calc_1`, etc.) para manter 100% de retrocompatibilidade com os arquivos `.s` existentes sem precisar alterar o script do linker (`MemoryMap.cfg`).

Regra de ouro: nunca aloque endereços de Direct Page com números hexadecimais manuais; use uma `.struct` no `ca65` para que o próprio assembler calcule os offsets pelo tamanho exato de cada campo e elimine colisões de memória.

