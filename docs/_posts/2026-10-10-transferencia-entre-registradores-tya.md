---
layout: post
title: "Transferência de Registradores e Tamanho de Dados com TYA"
date: 2026-10-10
categories: snes 65816
---

Durante o uso do registrador de índice `Y` para controle ou contagem, precisamos realizar operações aritméticas (como somas) sobre esse valor, o que não pode ser feito diretamente no próprio registrador de índice.

No W65C816, operações matemáticas exigem o uso do Acumulador (A). A instrução `TYA` (Transfer Y to Accumulator) resolve esse gargalo operando em modo implícito: ela copia o valor de `Y` para `A` sem alterar o conteúdo original de `Y`. Como o 65816 alterna tamanhos de registradores entre 8 e 16 bits, a transferência exige atenção: se `A` for 16 bits e `Y` for 8 bits, a parte alta de `A` é zerada; se `A` for 8 bits e `Y` for 16 bits, apenas os 8 bits menos significativos de `Y` são copiados.

```65816
LDY #$0A        ; Carrega o valor $0A no registrador Y
TYA             ; Copia Y para o Acumulador (A = $0A, Y permanece $0A)
CLC             ; Limpa a flag de carry antes da soma
ADC #$05        ; Soma 5 ao Acumulador (A = $0F, Y continua $0A)
```

Para realizar o cálculo, transferimos o valor de `Y` para `A` usando `TYA`, preparamos a aritmética com `CLC` e executamos a soma com `ADC`, preservando o contador original intacto em `Y`.

Regra de ouro: sempre verifique se os tamanhos (8 ou 16 bits) de `A` e `Y` estão alinhados antes de executar `TYA` (ou sua inversa, `TAY`) para evitar truncamento ou preenchimento indesejado nos bits superiores.