---
layout: post
title: "Prevenção de Underflow de Timers na RAM e Animações de N-Frames"
date: 2026-10-24
categories: snes 65816
---

Ao implementar os novos estados de preparação (`STATE_PREPARING`) e ataque (`STATE_ATACKING`) no PennyCrab, o inimigo congelava por quase 5 segundos antes de iniciar a animação. Além disso, o uso de `eor #$01` limitava as animações a apenas dois quadros, impedindo golpes ou movimentos com 3 ou mais frames.

Como a memória RAM do SNES inicia zerada no boot, executar `dec` em um timer não inicializado causa um *underflow* direto de `0` para `255` (`$FF`), fazendo a CPU esperar 255 frames (cerca de 4,25 segundos a 60Hz) antes de recarregar a velocidade correta. Já para animações com mais de 2 quadros, a inversão binária de bit não funciona.

```65816
; Incremento linear com teto rígido para N frames
lda PennyCrab + PennyCrabStruct::Attacking_Anim_Frame
clc
adc #1
cmp #ATTACK_MAX_FRAMES          ; Compara com o limite total de quadros
bcc SaveFrame
lda #0                          ; Reseta para o quadro inicial ao atingir o teto
SaveFrame:
sta PennyCrab + PennyCrabStruct::Attacking_Anim_Frame
```

Inicializamos explicitamente todos os timers de estado e animação no arquivo `Init.s` com suas velocidades padrão para eliminar o *underflow*. Para suportar N frames, substituímos o `eor #$01` por um incremento linear (`adc #1`) comparado contra uma constante de limite (`cmp #ATTACK_MAX_FRAMES`), resetando o acumulador para zero ao atingir o teto.

**Regra de ouro:** Toda variável de contador decrementada com `dec` no loop principal deve obrigatoriamente receber seu valor inicial na rotina de boot (`Init.s`).