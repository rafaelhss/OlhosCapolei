---
layout: post
title: "Proteção de Estado na Caminhada e Quebra de Deadlock no Descanso"
date: 2026-11-08
categories: snes 65816
---

Ao forçar `STATE_WALKING` incondicionalmente a cada frame de movimento, a animação das pernas dos inimigos congelou no primeiro quadro. Em seguida, ao bloquear a física durante o repouso, os inimigos passaram a descansar eternamente sem nunca voltar a andar.

Escrever o estado de caminhada na RAM 60 vezes por segundo reiniciava o ciclo lógico da animação e desperdiçava ciclos de escrita na WRAM. Por outro lado, quando o `Resting_Timer` expirava, a memória ainda guardava `STATE_RESTING`; como a rotina de física abortava imediatamente ao ler esse estado, ela nunca alcançava as linhas que restauravam `STATE_WALKING`, criando um bloqueio mútuo (*deadlock*).

```65816
        ; No orquestrador: limpa o estado de descanso assim que o timer expira
        lda a:VaderCrabStruct::State, y
        cmp #STATE_RESTING
        bne @SegueFluxoCaminhada
        lda #STATE_WALKING
        sta a:VaderCrabStruct::State, y
```

Aplicamos uma verificação prévia (`cmp #STATE_WALKING` / `beq`) antes de gravar o estado durante o movimento, poupando ciclos e deixando o cronômetro de animação rodar livremente. No orquestrador, adicionamos a transição explícita de volta para `STATE_WALKING` no exato frame em que o `Resting_Timer` termina, destravando o retorno à física normal.