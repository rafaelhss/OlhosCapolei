---
layout: post
title: "Prioridade de Sprites na OAM ($30/$70) e Limites de Chão no Eixo Y"
date: 2026-11-13
categories: snes 65816
---

Ao ativar as camadas BG1 (chão da rua) e BG2 (prédios ao fundo), os personagens apareciam na frente dos prédios, mas tinham os pés cortados atrás do chão cinza, além de conseguirem caminhar verticalmente para cima escalando as paredes dos prédios.

No SNES Mode 1, cada sprite na tabela OAM possui 2 bits de prioridade no 4º byte de atributos (`vhoopppc`, bits 5 e 4). Para um sprite ser renderizado na frente do BG1 e do BG2 simultaneamente, sua prioridade precisa ser máxima (`oo = 11`, equivalente a `$30` sem flip ou `$70` com flip horizontal). Quanto à movimentação vertical, como o asfalto começava na linha 20 de tiles (`Y = 160` pixels) e o sprite do herói possui 64 pixels de altura, o topo do sprite precisava ser travado antes de ultrapassar o meio-fio.

```65816
; Trava superior do eixo Y em ApplyEdgeCollisions (Pés param em 96 + 64 = 160)
CheckHeroTop:
        lda BigHero + BigHeroStruct::Y_Pos
        cmp #96
        bcs CheckHeroBottom         ; Se Y >= 96, está dentro da área da rua
        lda #96                     ; Trava o topo do sprite em Y = 96
        sta BigHero + BigHeroStruct::Y_Pos
        bra CollisionDone
```

Garantimos que os atributos na `OAMMIRROR` utilizem `$30` (direita) e `$70` (esquerda) para manter os personagens sobre o chão, e ajustamos a verificação superior em `ApplyEdgeCollisions` para travar `Y_Pos` em `96` (mantendo os pés em `Y = 160`).

Regra de ouro: comparar `Y_Pos` com o limite superior da rua (`cmp #96`) já protege simultaneamente contra o personagem subir nos cenários de fundo e contra underflow (`$FF`) no topo da tela.
