---
layout: post
title: "Detecção de Underflow em 8-bit para Colisão com as Bordas da Tela"
date: 2026-10-21
categories: snes 65816
---

Ao reorganizar o `GameLoop` para processar entradas, movimentação, colisões e renderização em etapas separadas, notamos que as travas das bordas esquerda e superior falhavam. O personagem encostava no canto e, ao insistir no direcional, atravessava a parede e reaparecia no lado oposto da tela.

Em aritmética sem sinal de 8-bit (`.a8`), as posições operam em um ciclo fechado de `0` a `255`. Quando o herói está próximo de `0` e o código subtrai sua velocidade máxima (`8` pixels com turbo), ocorre um *underflow* antes da checagem de colisão, fazendo o valor dar a volta para `248` (`$F8`). Como `248` é maior que `0`, comparações simples de limite mínimo falhavam e ignoravam a barreira.

```65816
CheckHeroLeft:
        lda Hero + HeroStruct::X_Pos
        cmp #HERO_SCREEN_SAFE_LIMIT ; Limite calculado (255 - velocidade max)
        bcc CheckHeroRight          ; Se X for menor, nao houve underflow
        lda #SCREEN_LEFT            ; Se deu underflow, trava no 0
        sta Hero + HeroStruct::X_Pos
        bra CheckHeroTop            ; Pula o teste da direita
```

Criamos a subrotina centralizada `ApplyEdgeCollisions` executada antes do desenho na OAM. Para eliminar números mágicos, definimos constantes automatizadas no `GameConstants.inc` (`HERO_SAFE_LIMIT` e `HERO_SCREEN_SAFE_LIMIT = SCREEN_RIGHT - HERO_SAFE_LIMIT`) que detectam quando a coordenada salta para o topo da faixa de 8-bit após um *underflow*, forçando o retorno para `SCREEN_LEFT` ou `SCREEN_TOP` e desviando com `bra` para evitar conflito com os testes das bordas opostas.

Em jogos 8-bit sem sinal, a detecção de colisão nas coordenadas zero exige verificar se o valor ultrapassou o teto máximo da faixa (`255 - velocidade`), capturando o transbordo negativo no instante em que ele ocorre.