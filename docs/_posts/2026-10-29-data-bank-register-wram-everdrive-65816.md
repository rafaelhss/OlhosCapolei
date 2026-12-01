---
layout: post
title: "Gerenciamento do Data Bank Register (B) e Modos de Endereçamento no ca65"
date: 2026-10-29
categories: snes 65816
---

Ao rodar o projeto no Everdrive, as rotinas de projéteis e itens caídos apresentavam comportamento errático e liam lixo de memória na WRAM, enquanto no emulador funcionavam aparentemente sem falhas. Além disso, ao tentar forçar endereçamento longo de 24 bits (`f:`) em instruções indexadas por `Y` para acessar structs, o montador `ca65` retornava o erro `Illegal addressing mode`.

O processador 65816 usa o registrador Data Bank (`B`) para completar o byte superior de endereços de 16 bits (`Absolute Indexed`). Em hardware real, ao sair do menu de um flashcart, o registrador `B` pode conter resíduos de outros bancos, fazendo a CPU ler dados da ROM em vez da WRAM. Somado a isso, a arquitetura 65816 não possui instrução `Absolute Long Indexed, Y`, e o `ca65` não aceita o prefixo `f:` combinado com campos de `.struct` indexados.

```65816
.proc UpdateProjectiles
        phb                             ; Salva o Data Bank original na pilha
        lda #.bankbyte(Projectile_Pool) ; Obtém o banco onde o linker alocou a WRAM
        pha
        plb                             ; Atualiza o registrador B
        ; ... leitura segura usando Absolute Indexed (,x ou ,y) ...
        plb                             ; Restaura o Data Bank original antes do rts
        rts
.endproc
```

A solução consolidada foi envolver as sub-rotinas de manipulação da WRAM em um bloco de preservação de banco (`phb` / `lda #.bankbyte(...)` / `pha` / `plb` no início, e `plb` antes do `rts`). Isso permitiu usar endereçamento absoluto padrão de 16 bits indexado por `X` e `Y` com segurança total no hardware real e sem erros de sintaxe no `ca65`.

Regra de ouro: sempre sincronize e restaure o Data Bank (`B`) em sub-rotinas reutilizáveis que acessam tabelas na WRAM ou ROM via indexação de 16 bits.