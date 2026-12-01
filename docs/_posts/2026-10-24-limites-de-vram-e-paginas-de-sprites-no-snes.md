---
layout: post
title: "Gerenciando o Limite de 16 KB da VRAM e Múltiplas Telas do YY-CHR"
date: 2026-10-24
categories: snes 65816
---

Ao adicionar o novo inimigo VaderCrab ao projeto, a planilha inicial de 8 KB no YY-CHR (ocupada pelo BigHero e pelo PennyCrab) atingiu o seu limite físico. A dúvida era como expandir o espaço gráfico para novos personagens sem precisar implementar sistemas complexos de carregamento dinâmico logo no início do desenvolvimento.

A PPU do SNES reserva estritamente 16 KB da VRAM para os gráficos de sprites (equivalente a 512 tiles de 8x8 em 4BPP), divididos pelo registrador `$2101` (`OBJSEL`) em duas páginas simultâneas de 8 KB: Página 0 (offset `$0000`) e Página 1 (offset `$1000`). Apenas quando o projeto ultrapassa essas duas telas simultâneas é que o streaming dinâmico via DMA durante o V-Blank torna-se obrigatório.

```65816
; Carga da Página 1 ($1000 VRAM) no Init.s e ativação nos layouts
pea $1000                       ; Destino na VRAM (Página 1)
pea VaderData                   ; Origem do segundo arquivo .chr na ROM
; ... (transferência DMA de #$2000 bytes / 8 KB)

; Na tabela de layout do VaderCrab:
.byte 0, 0, $24, $01            ; Bit 0 ligado ($01) aponta para a Página 1
```

Criamos um segundo arquivo binário `.chr` de 8 KB exclusivo para o VaderCrab, exportado na ROM e transferido via DMA no `Init.s` para o offset `$1000` da VRAM. Para que a PPU buscasse os tiles nessa segunda página, ativamos o Bit 0 (`$01`) no byte de atributos das tabelas de layout do novo inimigo.

**Regra de ouro:** Trabalhe com as duas páginas estáticas da VRAM (16 KB totais) enquanto consolida as mecânicas centrais do jogo; deixe o streaming dinâmico via DMA apenas para o momento de estruturar fases com dezenas de inimigos variados.