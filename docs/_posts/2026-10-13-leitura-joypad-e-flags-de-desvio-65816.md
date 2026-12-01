---
layout: post
title: "Leitura de Joypad, Máscaras de Bits e Flags de Desvio no 65816"
date: 2026-10-13
categories: snes 65816
---

Ao analisar a rotina `CheckUpButton` no código de controle do personagem, surgiu a dúvida sobre como o processador identifica botões pressionados ou segurados e como as instruções de desvio condicional (`BEQ`, `BNE`, `BCC`, `BCS`, `BMI` e `BPL`) reagem às operações lógicas e matemáticas.

No hardware do SNES, a leitura automática do controle gera uma palavra de 16 bits onde cada botão possui um bit exclusivo (como `$0800` para o botão Up). O processador não avalia o registrador `A` diretamente nos desvios, mas sim as flags de status alteradas pela última instrução: a Zero Flag (`Z`) para `BEQ`/`BNE`, a Carry Flag (`C`) para `BCC`/`BCS` e a Negative Flag (`N`) para `BMI`/`BPL`. Na subtração (`SBC`), o `SEC` obrigatório liga o Carry como reserva de empréstimo; se o resultado for menor que zero, o empréstimo consome o Carry (`C = 0`), ativando o `BCC`.

```65816
CheckUpButton:
        lda #$0000          ; zera A (16 bits)
        ora JOYTRIGGER1     ; junta botões recém-clicados
        ora JOYHELD1        ; junta botões já segurados
        and #UP_BUTTON      ; filtra apenas o bit $0800
        beq CheckUpButtonDone ; desvia se Z=1 (nenhum ativo)
```

Para consolidar a lógica de controle e física (como decrementar `CURR_ACCELERATION` sem causar underflow para `$FF`), combinamos testes prévios com `LDA` + `BEQ` antes de usar `DEC` ou `SBC`. Assim, evitamos que a variável ultrapasse o zero e vire um número negativo gigante que inverteria o movimento do sprite nos frames seguintes.

Regra de ouro: `ORA` liga bits, `AND` filtra bits, `SEC` + `SBC` exige `BCC` para detectar estouro abaixo de zero, e decrementos na RAM devem ser testados antes de executar para evitar underflow silencioso.