---
layout: post
title: "Arquitetura de Spawns de Fase e Estados de Pre-Spawn no SNES"
date: 2026-11-26
categories: snes 65816
---

Ao implementar inimigos que brotam de rachaduras no chão de forma pré-determinada ao longo da fase, surgiu a necessidade de fazer a rachadura já estar visível antes de o jogador alcançar o ponto, evitando que o buraco surgisse repentinamente na tela, além de organizar os eventos sem depender de instâncias fixas na memória.

Em jogos Beat 'em Up de SNES, devido aos limites de sprites na OAM e processamento de CPU, separa-se o pool fixo de entidades ativas na WRAM (recicladas durante o avanço) da tabela de eventos da fase gravada na ROM. Alocando o inimigo em um slot da WRAM no estado `STATE_PRE_SPAWN` assim que sua posição `Spawn_X` entra na margem próxima à borda direita da câmera (`Camera_X + 320`), a rotina de desenho passa a renderizar a rachadura antes do gatilho de ativação.

```65816
; Tabela de evento de spawn na ROM (8 bytes por inimigo)
.struct StageSpawnEvent
    Trigger_X       .word   ; Camera_X que dispara o salto (ex: $0120)
    Spawn_X         .word   ; Posição X no mundo da rachadura (ex: $01D0)
    Spawn_Y         .byte   ; Altura Y no chão
    Enemy_Type      .byte   ; Tipo do inimigo
    Attack_Sector   .byte   ; Quadrante alvo
    Spawn_Mode      .byte   ; 0 = Entrada normal, 1 = Pre-Spawn no chão
.endstruct
```

Implementamos a máquina de estados em duas etapas: `UpdatePreSpawnState` mantém o inimigo invulnerável alternando a animação do olho na rachadura até `Camera_X >= Trigger_Cam_X` (consumindo um `Spawn_Delay` opcional para variar o ritmo das emboscadas), e `UpdateSpawningState` aplica um deslocamento vertical parabólico lido de uma tabela em ROM antes de transicionar para `STATE_WALKING`.

A regra prática consolidada é desacoplar o momento de pré-carregamento visual (baseado na borda da câmera para evitar *pop-in*) do momento de ativação comportamental (`Trigger_Cam_X` + `Spawn_Delay`), mantendo estados de transição protegidos contra colisões e exibição prematura de HUD.