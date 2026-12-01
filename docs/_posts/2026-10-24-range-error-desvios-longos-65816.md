---
layout: post
title: "Resolvendo Range Error em Desvios Condicionais no ca65 (65816)"
date: 2026-10-24
categories: snes 65816
---

Ao expandir a máquina de estados dos inimigos (`PennyCrab.s` e `VaderCrab.s`), as sub-rotinas cresceram e o montador `ca65` interrompeu a compilação com erros como `Range error (218 not in [-128..127])` nas instruções `BRA` e `BNE`. Além disso, tentativas de usar pseudo-instruções como `LBNE` falharam com erro de sintaxe porque o ambiente não possuía essas macros habilitadas.

Na arquitetura 6502/65816, instruções de desvio relativo padrão (`BRA`, `BNE`, `BEQ`, `BCC`, `BCS`) utilizam um deslocamento de apenas 1 byte com sinal, limitando o salto a 127 bytes para frente ou 128 bytes para trás. O processador 65816 do SNES oferece nativamente o `BRL` (*Branch Relative Long*), que usa 16 bits e alcança até 32.767 bytes, mas não possui versões longas nativas para os desvios condicionais.

```65816
; Em vez de: BNE LabelDistante (estoura 127 bytes)
    BEQ @Continuar          ; Inverte a condição para um pulo curto de 1 linha
    BRL LabelDistante       ; Pulo longo incondicional de 16 bits
@Continuar:
```

Para desvios incondicionais distantes, substituímos o `BRA` diretamente por `BRL`. Para desvios condicionais como `BNE` ou `BCC`, aplicamos a técnica de inversão lógica: trocamos o teste pela condição oposta (`BEQ` ou `BCS`) para pular apenas a próxima instrução, e logo abaixo inserimos um `BRL` apontando para o destino distante.

Regra de ouro: sempre que uma label ultrapassar 127 bytes em um desvio condicional no `ca65`, inverta a condição para um salto curto local e delegue o salto longo ao `BRL`.