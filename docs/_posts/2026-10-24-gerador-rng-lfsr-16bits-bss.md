---
layout: post
title: "Implementando RNG (LFSR 16-bits) Limpo no Segmento BSS"
date: 2026-10-24
categories: snes 65816
---

Precisávamos criar uma função `rand()` em `src/common/Util.s` para tomar decisões pseudoaleatórias na IA dos inimigos. Durante a implementação, ocorreram erros de compilação (`Range error (44257 not in [0..255])`) ao manipular constantes de 16 bits e um erro de linkagem (`Missing memory area assignment for segment 'ZEROPAGE'`) seguido de um aviso de dados inicializados no segmento `BSS`.

O `ca65` assume o Acumulador em modo de 8 bits (`.a8`) por padrão, rejeitando literais maiores que 255 sem diretivas explícitas de tamanho. Além disso, o `MemoryMap.cfg` do projeto mapeia a RAM global apenas no segmento `BSS` (iniciando em `$001000`), exigindo endereçamento absoluto de 16 bits e proibindo valores pré-inicializados em tempo de compilação.

```65816
.segment "BSS"
rng_seed: .res 2            ; Apenas reserva 2 bytes vazios na RAM

.proc rand
    REP #$20                ; Hardware em 16-bits
    .A16                    ; Diretiva para o ca65 aceitar literais de 16-bits
    LDA a:rng_seed          ; Prefixo 'a:' força endereço absoluto de 16-bits
    LSR
    BCC @SemXOR
    EOR #$B400              ; Polinômio padrão de 16-bits
@SemXOR:
    STA a:rng_seed
    SEP #$20                ; Restaura hardware e montador para 8-bits
    .A8
    RTS
.endproc
```

Isolamos a semente na `BSS` usando `.res 2`, criamos a sub-rotina `InitRNG` para injetar o valor inicial `#$ACE1` em tempo de execução no boot do jogo, e chaveamos o processador e o montador temporariamente para 16 bits (`REP #$20` / `.A16`) dentro de `rand`, forçando o acesso à memória com o prefixo `a:`.

Mantenha o segmento `BSS` estritamente limpo com `.res` e inicialize sementes de RNG via código no boot, garantindo que a semente nunca seja zero.