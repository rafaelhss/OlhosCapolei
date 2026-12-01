---
layout: post
title: "Perseguição Beat 'em Up: Compensação de Centros e Tolerância Vertical"
date: 2026-10-24
categories: snes 65816
---

Durante a implementação da inteligência artificial do PennyCrab, surgiram três falhas de comportamento: a comparação direta de endereço de memória no `cmp`, o desalinhamento visual ao parar perto do BigHero dependendo do lado de aproximação, e a dificuldade do inimigo em engatilhar ataques devido à exigência de alinhamento exato no eixo Y.

No 65816, somar ou subtrair constantes direto no operando de um `cmp` altera o endereço lido na RAM em vez de calcular a distância em pixels. Além disso, como o BigHero tem 32px de largura (centro em +16) e o PennyCrab tem 64px (centro em +32), medir a distância pela âncora superior esquerda `(0,0)` causa assimetria. Por fim, no plano de profundidade de um Beat 'em Up, o eixo Y precisa de uma janela de tolerância para o combate fluir.

```65816
; Distância absoluta entre centros: |(PennyCrab_X + 32) - (BigHero_X + 16)|
lda PennyCrab + PennyCrabStruct::X_Pos
clc
adc #16                         ; Diferença pré-calculada dos centros (32 - 16)
sec
sbc BigHero + BigHeroStruct::X_Pos
bcs CalculateAbsoluteDistance
eor #$FF                        ; Complemento de 2 para positivar (módulo)
clc
adc #1
```

Calculamos a distância absoluta (módulo) via complemento de 2 após somar `#16` ao X do inimigo para igualar os centros reais, comparando o resultado com a constante imediata `#ENEMY_ATTACK_DISTANCE`. Aplicamos a mesma lógica de módulo no eixo Y usando `#ENEMY_ATTACK_Y_RANGE`, e usamos uma flag temporária na Direct Page (`$01`) para garantir que a animação das pernas só pare quando ambos os eixos atingirem o alvo.