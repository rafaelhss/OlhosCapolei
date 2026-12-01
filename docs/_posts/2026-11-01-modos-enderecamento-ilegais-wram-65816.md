---
layout: post
title: "Modos de Endereçamento Ilegais na WRAM e Acesso Indexado por Y no 65816"
date: 2026-11-01
categories: snes 65816
---

Durante a manipulação de structs dinâmicas de armas na WRAM do projeto OlhosCapolei, a tentativa de decrementar ou zerar timers diretamente na memória utilizando endereçamento indexado por Y resultava em falhas de compilação ou comportamento inesperado.

Na arquitetura do processador 65816, instruções de modificação direta na memória como `DEC endereço, Y` ou `STZ endereço, Y` não existem no modo absoluto indexado por Y (embora o `STZ` comum não indexado seja válido).

```65816
; Forma segura para modificar structs indexadas por Y em modo .a8
lda a:WeaponStruct::Melee_Timer, y
dec
sta a:WeaponStruct::Melee_Timer, y
```

Para resolver o problema mantendo o acumulador travado em 8-bit (`.a8`) e os índices em 16-bit (`.i16`), padronizamos o carregamento explícito para o acumulador utilizando o prefixo absoluto `a:`, realizando a operação aritmética no registrador A e gravando o resultado de volta na WRAM.

Regra de ouro: nunca tente alterar ou zerar variáveis indexadas por Y diretamente na WRAM; sempre passe pelo acumulador com o prefixo `a:`.