---
layout: post
title: "Sistema de Cerco por Setores e Evasão Diagonal sem Jitter"
date: 2026-11-08
categories: snes 65816
---

Ao tentar fazer os inimigos cercarem o herói por quadrantes específicos (`Attack_Sector`) sem atravessar o sprite do jogador, enfrentamos três problemas em sequência: subida infinita até o teto, travamento parado e tremedeira vertical (*jitter*) quando alinhados na mesma linha horizontal do herói.

Bloquear completamente o eixo X durante o desvio vertical fazia o inimigo ignorar seu alvo lateral ou alternar freneticamente entre "acima" e "abaixo" a cada frame quando a diferença em Y era de apenas 1 ou 2 pixels. Além disso, avaliar os eixos X e Y de forma independente fazia o inimigo disparar ataques mesmo estando longe horizontalmente, apenas por já estar na altura correta.

```65816
        ; Isolamento de eixos: só entra na checagem de ataque se X já estiver perto
        cmp #ENEMY_ATTACK_DISTANCE
        bcc @PertoNoX
        ; Caso contrário, caminha no X e apenas alinha o Y sem engajar ataque
```

Criamos pontos-alvo dinâmicos deslocados a partir do herói (`SECTOR_OFFSET_X` e `SECTOR_OFFSET_Y`) e implementamos uma zona de evasão bidimensional que contorna o corpo do herói movendo X e Y simultaneamente quando ambos estão próximos demais (`X < 24` e `Y < 16`). Por fim, isolamos a árvore de decisão para exigir proximidade simultânea em X e em Y antes de mudar para `STATE_PREPARING`.