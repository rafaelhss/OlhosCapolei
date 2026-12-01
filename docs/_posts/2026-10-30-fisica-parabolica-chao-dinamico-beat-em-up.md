---
layout: post
title: "Cálculo de Chão Dinâmico (Target_Y) para Projéteis em Beat 'em Up"
date: 2026-10-30
categories: snes 65816
---

Ao implementar o arremesso da pedra (`WeaponA`) em trajetória parabólica, comparar a altura da pedra com um valor fixo de tela (como `Y = 160`) ou ler a posição atual do pé do herói em tempo real causava inconsistências visuais na profundidade do cenário (eixo Z/Y). Se o herói andasse para cima ou para baixo enquanto a pedra voava, o ponto de impacto no chão mudava no meio do voo.

Em um Beat 'em Up com movimentação em profundidade, cada entidade no ar precisa manter a referência exata do plano horizontal em que foi lançada. Como o jogador continua livre para se mover durante a parábola, o objeto arremessado deve se desconectar das coordenadas do herói no instante do disparo.

```65816
; No disparo (ProcessWeaponAttack): salva o snapshot do chão
lda BigHero + BigHeroStruct::Y_Pos
clc
adc #32
sta WeaponA + WeaponStruct::Target_Y

; Na física (UpdateProjectiles): ignora solo enquanto sobe (Speed_Y negativa)
lda WeaponA + WeaponStruct::Speed_Y
bmi @Exit
lda WeaponA + WeaponStruct::Y_Pos
cmp WeaponA + WeaponStruct::Target_Y
bcc @Exit
```

Adicionamos o campo `Target_Y` na `WeaponStruct` para armazenar a coordenada exata do pé do herói no momento em que o botão Y é pressionado. Na rotina `UpdateProjectiles`, usamos a instrução `bmi` para ignorar o teste de colisão com o solo enquanto a velocidade vertical for negativa (subida), validando o pouso apenas quando a gravidade puxa a pedra de volta até cruzar `Target_Y`.