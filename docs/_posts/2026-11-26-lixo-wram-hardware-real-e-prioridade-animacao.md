---
layout: post
title: "Diferença entre Emulador e Hardware Real: Lixo de WRAM no Boot"
date: 2026-11-26
categories: snes 65816
---

Ao rodar a ROM no hardware real do SNES, os inimigos não apareciam na rachadura e surgiam diretamente com a animação de dano (`Hurt`), comportamento que não acontecia nos testes em emulador.

Enquanto muitos emuladores inicializam a WRAM zerada, o hardware real do SNES liga com valores aleatórios na memória. Como `HurtTimer` não era explicitamente zerado na inicialização da struct (`SetupDefaultMeleeStats` e `SetupPreSpawnMeleeStats`) e `ResolveAnimationFrame` verificava `HurtTimer` antes de checar `State`, qualquer valor diferente de zero forçava o frame de `Hurt`.

```65816
; Zerar timers na inicialização e priorizar estados de spawn:
stz a:MeleeCrabStruct::HurtTimer, x
stz a:MeleeCrabStruct::Spawn_Vel_Y, x
stz a:MeleeCrabStruct::Spawn_Anim_Timer, x
```

Garantimos que todos os timers e flags (`HurtTimer`, `Resting_Timer`, `Dying_Timer`, `Hitbox_Active`) sejam explicitamente zerados com `stz` nas rotinas de setup do `Init.s`, e reordenamos `ResolveAnimationFrame` em `MeleeCrab.s` para avaliar `STATE_PRE_SPAWN` e `STATE_SPAWNING` antes de testar `HurtTimer`.

Regra de ouro: nunca presuma que variáveis na WRAM começam em zero; inicialize cada campo explicitamente para garantir paridade entre emulador e console real.