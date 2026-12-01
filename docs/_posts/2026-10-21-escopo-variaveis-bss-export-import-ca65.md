---
layout: post
title: "Resolvendo conflitos de escopo e BSS entre múltiplos arquivos no ca65"
date: 2026-10-21
categories: snes 65816
---

Após migrar as entidades para structs na WRAM, o Herói e o Inimigo continuavam nascendo presos na posição `(0,0)` da tela, ignorando as coordenadas gravadas em `Init.s`. Durante a tentativa de organizar os arquivos, também ocorreram erros de compilação no linker `ld65` (`Missing memory area assignment for segment 'BSS'`) e conflitos de tamanho de símbolo (`Address size mismatch`).

Quando diretivas de alocação de memória (`.segment "BSS"` e `.tag`) são colocadas dentro de um arquivo `.inc` incluído por vários módulos `.s`, o montador cria cópias locais distintas da mesma variável para cada arquivo objeto. Assim, `Init.s` escrevia em um endereço da RAM enquanto `Hero.s` e `Enemy.s` liam de outro endereço não inicializado.

```65816
; Em Main.s (alocação física única na RAM)
.segment "BSS"
.export Hero, InimigoGrande
Hero:          .tag HeroStruct
InimigoGrande: .tag EnemyStruct

; Em Init.s, Hero.s e Enemy.s (consumo do mesmo endereço)
.import Hero, InimigoGrande
```

Para resolver definitivamente, vinculamos o segmento `BSS` à região de RAM no arquivo de configuração `.cfg` (`load = WRAMPAGE, type = bss`), removemos qualquer alocação de memória ou diretiva `.global` de dentro do `.inc`, alocamos as structs fisicamente apenas uma vez no final de `Main.s` com `.export` e as importamos nos demais arquivos com `.import`.

Arquivos `.inc` devem conter apenas constantes e definições de formato (`.struct`); a alocação física na RAM deve ocorrer em um único arquivo `.s`.