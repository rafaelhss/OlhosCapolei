---
layout: post
title: "Erro de Range no ca65: Rastreamento Linear das Diretivas .a8 e .a16"
date: 2026-11-26
categories: snes 65816
---

Durante a compilação da rotina `UpdateMenu` no arquivo `Main.s`, o assembler `ca65` interrompeu o build na linha 1248 com a mensagem `Error: Range error (1024 not in [0..255])`. O problema aconteceu na instrução `bit #DOWN_BUTTON` logo após um desvio condicional (`beq @CheckDown`), mesmo com o acumulador tendo sido configurado para 16-bit via `rep #$20` no início da sub-rotina.

A causa raiz está na forma como o `ca65` interpreta o tamanho dos registradores do processador 65816. As diretivas `.a8` e `.a16` são processadas de maneira estritamente linear durante a montagem (de cima para baixo no código-fonte), sem acompanhar as ramificações do fluxo de execução da CPU. Como a diretiva `.a8` foi declarada dentro do bloco que trata o botão `UP` antes do rótulo `@CheckDown:`, o assembler passou a considerar o acumulador como 8-bit para todas as linhas seguintes, rejeitando a constante `DOWN_BUTTON` (`1024` / `$0400`) por exceder o limite de 1 byte (`[0..255]`).

```65816
        beq @CheckDown
        sep #$20
        .a8
        stz Current_Stage       ; Seleciona Fase 1 (0)
        bra @CheckStart

@CheckDown:
        .a16                    ; Reafirma ao ca65 que A segue em 16-bit neste desvio
        bit #DOWN_BUTTON
```

Para corrigir o erro, inserimos a diretiva `.a16` imediatamente abaixo do rótulo `@CheckDown:`, sincronizando o estado interno do assembler com o tamanho real de 16 bits em que o acumulador chega naquele desvio, além de garantir o retorno explícito para `.a8` antes de prosseguir para `@CheckStart`.

Regra de ouro: sempre que um rótulo de destino de desvio condicional (`beq`, `bne`, `bra`) vier fisicamente abaixo de uma troca de tamanho de registrador (`.a8`/`.a16` ou `.i8`/`.i16`), redeclare explicitamente a diretiva correspondente ao estado real da CPU naquele caminho.