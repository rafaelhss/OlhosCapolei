---
layout: post
title: "Armadilhas de Depuração: Lendo Endereços de Memória Não Inicializados"
date: 2026-10-02
categories: snes 65816
---

Durante os testes de comparação de valores, carreguei `#$05` no acumulador (`A`), mas ao final da execução o código sempre entrava na rotina `ehzero:` e atribuía `$DD` ao registrador `X`, como se o valor testado fosse zero.

A causa raiz foi um erro de estado na memória causado por uma linha comentada durante a depuração. A instrução `;STA $0008` estava desativada com ponto e vírgula, impedindo que o valor `#$05` do acumulador fosse gravado na RAM. Como o ambiente inicia a memória zerada (`$00`), a instrução seguinte `LDA $0008` sobrescreveu o acumulador com o valor `$00` padrão daquele endereço, fazendo com que `CMP #$00` ativasse a flag de Zero (`Z`) e disparasse o `BEQ ehzero`.

```65816
LDA #$05
STA $0008        ; Linha descomentada para gravar o valor do acumulador na RAM

LDA $0008        ; Lê corretamente o valor $05 salvo anteriormente
CMP #$00
BEQ ehzero       ; Agora não é acionado, pois a flag Z permanece limpa
BNE naozero
```

A solução foi remover o ponto e vírgula da instrução `STA \$0008`, garantindo que o valor carregado inicialmente no acumulador fosse efetivamente persistido no endereço de memória antes da leitura e comparação.

Ao comentar trechos de código durante testes em Assembly, verifique sempre se instruções de escrita (`STA`) não ficaram isoladas de suas respectivas leituras (`LDA`), evitando operar sobre lixo de memória ou valores padrão de inicialização.