---
layout: post
title: "Aplicando Knockback no Golpe Final e Priorizando Sprites de Morte no 65816"
date: 2026-12-02
categories: snes 65816
---

Ao implementar o quarto golpe (golpe derradeiro) no inimigo `MeleeCrab`, configuramos o `Main.s` para ativar `Knockback_Vel_X` e `HurtTimer` quando o HP chegava a zero. No entanto, o inimigo morria parado no lugar em vez de sofrer o arremesso horizontal de 120 pixels, além de correr o risco de exibir o sprite errado durante o recuo.

A causa raiz estava em dois bloqueios na máquina de estados em `MeleeCrab.s`. Primeiro, no início de `MoveMeleeCrab`, a verificação `@CheckDying` desviava imediatamente para `UpdateDyingState` e encerrava a rotina com `rts`, pulando o bloco `CheckHurt` responsável por integrar `Knockback_Vel_X` na posição `X_Pos` em 16 bits. Segundo, na rotina `ResolveAnimationFrame`, o `HurtTimer` era testado antes de `STATE_DYING`, fazendo com que o frame de dano comum tivesse prioridade sobre os frames de animação de morte enquanto o timer estivesse ativo.

```65816
.proc ResolveAnimationFrame
        lda a:MeleeCrabStruct::State, y
        cmp #STATE_DYING
        beq @CheckDyingFrame    ; Prioridade máxima para a animação de morte

        lda a:MeleeCrabStruct::HurtTimer, y
        beq @CheckStates
        lda #4                  ; Frame de Hurt normal apenas se estiver vivo
        rts
```

Para resolver o problema, replicamos o decremento de `HurtTimer` e a lógica de deslocamento horizontal (com alternância de acumulador via `rep #\$20` e `sep #\$20` para somar ou subtrair a velocidade em `X_Pos` respeitando os limites do cenário) diretamente no início de `UpdateDyingState`. Em paralelo, invertemos a ordem de checagem em `ResolveAnimationFrame` para garantir que `STATE_DYING` sempre selecione os sprites de morte, mantendo o efeito visual de piscar (`HurtTimer` nos frames ímpares de `DrawMeleeCrab`) durante os primeiros 20 frames do arremesso final.

Regra de ouro: quando uma entidade entra em um estado terminal que dá `rts` antecipado no loop principal de movimento, qualquer física residual (como recuo ou inércia) precisa ser processada dentro do próprio estado, e a árvore de decisão de sprites deve sempre priorizar estados terminais antes de timers genéricos de dano.