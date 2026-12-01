---
layout: post
title: "Resolvendo Range Error e escopo de labels locais (@) em procedimentos ca65"
date: 2026-11-03
categories: snes 65816
---

Ao expandir a rotina de colisão `ApplyMeleeWeaponCollisions` na `Main.s` e a IA em `VaderCrab.s`, o montador acusou `Error: Range error (142 not in [-128..127])` e, em seguida, `Error: Symbol '@NoCollision' is undefined`.

No 65816, instruções de desvio condicional (`beq`, `bne`, `bcc`, `bcs`) usam deslocamento relativo de 8 bits com sinal, alcançando no máximo 127 bytes. Além disso, no `ca65`, rótulos locais iniciados com `@` exigem um rótulo pai sem `@` declarado antes deles dentro do `.proc` para ancorar seu escopo.

```65816
.proc ApplyMeleeWeaponCollisions
MeleeStart:                         ; Rótulo pai ancora o escopo do .proc
        lda a:WeaponStruct::Hitbox_Active, y
        bne @CheckTarget            ; Salto curto (3 bytes) para o próximo passo
        jmp @Exit                   ; Salto longo absoluto (sem limite de 127 bytes)
```

Invertemos a lógica das condicionais para saltarem apenas 3 bytes para o próximo passo válido e usamos `jmp` absoluto para sair da rotina, garantindo também a presença de um rótulo pai no topo do `.proc`.