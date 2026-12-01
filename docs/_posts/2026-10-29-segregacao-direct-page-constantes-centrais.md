---
layout: post
title: "Evitando Colisões de Memória com Mapa Centralizado da Direct Page"
date: 2026-10-29
categories: snes 65816
---

Ao ativar `DrawProjectiles` no loop principal, sprites fantasmas e pedaços desalinhados da matriz do `VaderCrab` passavam a ser renderizados na tela, destruindo o visual do `BigHero`. Comentar a chamada de desenho dos projéteis fazia o erro desaparecer imediatamente.

A causa raiz era uma colisão direta de endereços na Direct Page (`z:$04` e `z:$06`). Tanto `DrawProjectiles` (em `Weapon.s`) quanto `DrawBigHero` (em `BigHero.s`) utilizavam os mesmos endereços numéricos absolutos como rascunho de índice e backup de OAM dentro do mesmo ciclo gráfico, sobrescrevendo o ponteiro de leitura de animação do herói.

```65816
; --- Zona Exclusiva do Subsistema do Herói (BigHero.s) ---
DP_HERO_LAYOUT_PTR      = $04   ; Ocupa $04 e $05
DP_HERO_OAM_BACKUP      = $06   ; Ocupa $06 e $07
; --- Zona Exclusiva do Subsistema de Armas e Projéteis (Weapon.s) ---
DP_WEAPON_TILE_TMP      = $08   ; Ocupa $08
DP_WEAPON_OAM_BACKUP    = $0A   ; Ocupa $0A e $0B
DP_WEAPON_POOL_PTR      = $0C   ; Ocupa $0C
```

Criamos um mapa único e formal de alocação da Direct Page dentro de `GameConstants.inc`, segregando faixas exclusivas para uso volátil geral, para o subsistema do herói e para o subsistema de armas, substituindo todos os literais `z:$XX` pelos nomes das constantes.

Nunca utilize endereços numéricos soltos na Direct Page entre módulos diferentes; centralize cada byte em constantes nomeadas para evitar sobreposição silenciosa de dados.