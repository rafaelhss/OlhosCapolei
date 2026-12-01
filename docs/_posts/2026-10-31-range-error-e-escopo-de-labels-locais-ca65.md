---
layout: post
title: "Resolvendo Range Error e Conflitos de Labels Locais com @ no ca65"
date: 2026-10-31
categories: snes 65816
---

Ao expandir a rotina `UpdateMeleeCombo` com os cálculos de hitbox direcional e chaveamento de frames, a compilação falhou com `Error: Range error (139 not in [-128..127])` nas instruções `bcs`. Em seguida, ao reorganizar os desvios usando rótulos iniciados com `@`, o montador acusou `Symbol '@SetFrame2' is already defined` e erro na diretiva `.size`.

Instruções de desvio condicional relativo no 65816 (`bcs`, `bcc`, `beq`, `bne`) possuem alcance limitado a um byte com sinal (`-128` a `+127` bytes). Além disso, no montador `ca65`, rótulos prefixados com `@` são símbolos estritamente locais cujo escopo é quebrado sempre que uma label global aparece no meio do bloco, causando perda de referência ou colisão de nomes dentro da mesma `.proc`.

```65816
        ; Inversão do branch condicional para usar salto absoluto longo (jmp)
        lda a:WeaponStruct::Melee_Timer, y
        cmp Combo_Data_Table + 1, x
        bcc NaoEhFrame0
        jmp SetFrame0                   ; Alcance irrestrito no banco de código

NaoEhFrame0:
```

Resolvemos o problema eliminando o prefixo `@` dos rótulos internos dentro das procedures (mantendo nomes explícitos e sem símbolos anônimos `+`/`-`) e invertendo a condição do branch curto (`bcc`) para pular sobre uma instrução de salto absoluto (`jmp`) sempre que o destino ultrapassar 127 bytes.

**Regra de ouro:** Quando um branch condicional ultrapassar 127 bytes no `ca65`, inverta o teste lógico para pular um `jmp` absoluto e evite prefixar labels com `@` em procedures extensas.