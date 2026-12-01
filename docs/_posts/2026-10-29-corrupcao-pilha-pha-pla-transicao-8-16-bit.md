---
layout: post
title: "Tela Preta e Crash por Desalinhamento de Pilha (pha/pla) entre Modos 8-bit e 16-bit"
date: 2026-10-29
categories: snes 65816
---

Ao pressionar o botão Y para arremessar uma pedra, o jogo sofria um colapso total, resultando em tela preta e desaparecimento de todos os elementos gráficos. Ao isolar as instruções de `SpawnThrowable`, identificamos que comentar o `pha` inicial evitava o travamento do console.

No processador 65816, instruções de pilha como `pha` e `pla` empurram e puxam 1 ou 2 bytes dependendo do tamanho atual do acumulador (`.a8` ou `.a16`). Quando uma rotina faz `pha` em 8 bits e invoca sub-rotinas internas que chaveiam o acumulador com `rep #$20` e `sep #$20` (como `GetWeaponData`), qualquer desalinhamento de estado faz o `pla` puxar bytes errados, corrompendo o endereço de retorno armazenado na pilha para o `rts`.

```65816
.proc SpawnThrowable
        sta z:DP_WEAPON_TILE_TMP        ; Salva o Tile_ID na Direct Page em vez da pilha
        ; ... busca slot e chama GetWeaponData ...
        lda z:DP_WEAPON_TILE_TMP        ; Resgata o Tile_ID sem tocar no Stack Pointer
        sta Projectile_Pool + ProjectileEntity::Tile_ID, x
```

Eliminamos completamente o uso de `pha` e `pla` para transporte de variáveis locais na rotina `SpawnThrowable`, passando a salvar o `Tile_ID` do arremessável e o backup do registrador `X` diretamente em endereços dedicados da Direct Page.

Priorize o armazenamento na Direct Page para variáveis temporárias em rotinas que cruzam fronteiras de 8-bit e 16-bit, mantendo o ponteiro de pilha intacto para os retornos de sub-rotina.