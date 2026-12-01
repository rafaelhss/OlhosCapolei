---
layout: post
title: "Controle de Fluxo e o Comportamento Fall-Through de Labels em Assembly"
date: 2026-10-02
categories: snes 65816
---

Ao testar desvios condicionais (`BEQ` e `BNE`) para separar rotinas de verificação de zero e não-zero, notei que o código estava executando todos os blocos em sequência. Mesmo quando a condição desviava corretamente para o label `naozero:`, o registrador `X` acabava sempre sobrescrito com o valor `$DD` pertencente ao label `ehzero:`.

Em Assembly, os labels não funcionam como blocos isolados ou escopos de funções de linguagens de alto nível; eles são apenas marcações de endereço na memória. Por padrão, a execução do processador é estritamente sequencial (comportamento conhecido como *fall-through*): após executar a última instrução de um label, o contador de programa simplesmente avança para a instrução da linha seguinte, invadindo o próximo label se não houver um desvio explícito.

```65816
naozero:
    LDX #$BB
    JMP fim      ; Desvio explícito obrigatório para não invadir o próximo label

ehzero:
    LDX #$DD

fim:
    STA $0002
```

Para resolver o problema, adicionamos uma instrução de salto incondicional (`JMP fim`) ao final do bloco `naozero:`. Dessa forma, após carregar `#$BB` no registrador `X`, o fluxo salta diretamente para a rotina de encerramento, pulando o bloco `ehzero:`.

Regra de ouro: em Assembly, sempre encerre blocos condicionais intermediários com uma instrução de desvio (`JMP` ou `BRA`) para evitar que a execução vaze sequencialmente para o label adjacente.