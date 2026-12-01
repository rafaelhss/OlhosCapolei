---
layout: post
title: "Estrutura de Frame Data, Hitstop e Input Buffer em Golpes de Beat 'em Up"
date: 2026-11-06
categories: snes 65816
---

Ao analisar a cadência de combate e a resposta de comandos ao pressionar o botão de ataque repetidamente, observamos que um golpe não é cancelado no meio da execução para reiniciar o mesmo movimento, mas a velocidade de encadeamento muda drasticamente dependendo se o ataque atinge ou não o oponente.

No motor de combate a 60 fps, cada ataque (com duração total média de 20 a 40 frames) é dividido em três estados rígidos: *Startup* (4 a 8 frames de preparação sem caixa de colisão), *Active* (apenas 2 a 6 frames em que a *hitbox* está ativa) e *Recovery* (10 a 25 frames de retorno à postura base, onde o personagem fica vulnerável). Se o golpe errar o alvo (*whiff*), o jogo obriga o cumprimento integral dos ~20 frames, usando um *Input Buffer* na RAM durante os frames finais de recuperação para disparar o próximo ataque imediatamente no primeiro frame livre.

Quando o golpe acerta a *hitbox* do inimigo, o código aciona o *Hitstop*, congelando as animações do atacante e do alvo por 4 a 8 frames para dar peso ao impacto. Durante essa janela de congelamento e reação (*hit stun*), o motor aceita o comando armazenado no *Input Buffer* e cancela grande parte dos frames restantes de *Recovery*, permitindo que o próximo golpe da sequência de combo inicie muito mais rápido do que um ataque desferido no vazio.

Regra de ouro: a cadência de ataques não é controlada abortando animações ativas, mas condicionando o corte dos *Recovery Frames* à detecção de impacto durante o *Hitstop* combinada à leitura do *Input Buffer*.