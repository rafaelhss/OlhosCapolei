---
layout: post
title: "Câmera Lenta na Morte e Tela de Game Over no BG3"
date: 2026-11-30
categories: snes 65816
---

Ao sofrer o golpe fatal, o herói precisava ser arremessado para trás em câmera lenta (estilo beat 'em up arcade) e, ao término da animação de queda, congelar a ação exibindo uma faixa preta com o texto `GAME OVER` no centro da tela até o jogador pressionar Start.

No loop principal sincronizado por `wai`, o efeito de câmera lenta é obtido executando a lógica de movimento e física apenas quando um contador de frames (`SlowMo_Counter`) é múltiplo de 4 (`and #%00000011`), enquanto os outros 3 frames apenas aguardam a interrupção NMI mantendo o quadro anterior na tela. Quando o estado muda para `STATE_DEAD`, toda a atualização lógica é ignorada e o NMI escreve uma faixa de 3 linhas no tilemap do BG3 (`$51A9`, `$51C9`, `$51E9`) usando um tile sólido preto (`$0F`) e os caracteres com prioridade `$20`.

```65816
        cmp #STATE_DYING
        bne @NormalGameSpeed
        inc SlowMo_Counter
        lda SlowMo_Counter
        and #%00000011                  ; Roda a lógica apenas 1 a cada 4 frames
        beq @NormalGameSpeed
        jmp GameLoop                    ; Nos outros 3 frames, apenas aguarda o wai
```

Adicionamos `TriggerHeroDamageEffect` no hit fatal para aplicar o knockback em câmera lenta, implementamos o congelamento com leitura de `START_BUTTON` em `GameLoop` para retornar a `InitMenuScreen` e adicionamos o banner `GAME OVER` no `UpdateBG3HUD`.