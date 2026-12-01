---
layout: post
title: "Arquitetura Data-Driven para Multiplas Armas com Indirecao de Ponteiros no 65816"
date: 2026-11-04
categories: snes 65816
---

Ao expandir o sistema de combate de OlhosCapolei para suportar múltiplas armas (Madeira, Pistola e Corrente) sem depender de cadeias repetitivas de `cmp` e `beq`, precisamos generalizar a antiga `Weapon_Wood_Anims_Table` e o carregamento de layouts estáticos (`@LoadDefaultLayout`).

Uma matriz tridimensional única exigiria multiplicações complexas em tempo de execução. A solução mais eficiente no 65816 é usar indireção de ponteiros em dois níveis: uma tabela mestre indexada pelo `Weapon_ID` aponta para a sub-tabela específica daquela arma (matriz linear 3x3), além de tabelas separadas para os estados neutros de chão e mão (`Weapon_Ground_Table` e `Weapon_Picked_Table`). No montador `ca65`, leituras indexadas por `Y` na ROM exigem o prefixo absoluto `a:` em vez de `f:`, evitando erro de modo de endereçamento ilegal.

```65816
; Busca da sub-tabela da arma em modo 16-bit (.a16)
lda a:WeaponStruct::Weapon_ID, x
and #$00FF                      ; Limpa byte alto antes de indexar
asl                             ; Multiplica ID por 2 (tamanho de .addr)
tay
lda a:Weapon_Anims_Table, y     ; Prefixo 'a:' obrigatorio no ca65
sta z:DP_VADER_LAYOUT_PTR
```

Criamos a `Weapon_Anims_Table`, `Weapon_Ground_Table` e `Weapon_Picked_Table` na ROM, além da variável isolada `DP_TEMP_CALC` na Direct Page para o cálculo `(Anim_Variation * 3) + Melee_Frame`. Também removemos a trava estática de `WEAPON_ID_WOOD` em `BigHero.s` para liberar o disparo de ataque com qualquer arma multi-tile.

Regra de ouro: ao transferir um índice calculado em 8 bits para um registrador `Y` de 16 bits (`tay`), sempre abra o acumulador (`rep #$20`) e aplique `and #$00FF` antes do deslocamento (`asl`) para evitar ler lixo do byte alto e causar estouro de memória.