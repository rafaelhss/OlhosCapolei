---
layout: post
title: "Resolvendo Illegal Addressing Mode com STZ e DEC indexados por Y no ca65"
date: 2026-11-03
categories: snes 65816
---

Ao tentar compilar o controle de animação de ataque corpo a corpo em `Weapon2.s`, o montador `ca65` acusou `Error: Illegal addressing mode` nas linhas onde tentávamos usar o prefixo `f:` com campos de estruturas ou executar `stz` e `dec` diretamente em campos indexados pelo registrador `Y`.

No processador 65816 do Super Nintendo, o modo de endereçamento absoluto indexado por `Y` (`addr, y`) não possui opcodes eletrônicos correspondentes para as instruções `STZ` (Store Zero) e `DEC` (Decrement) — essas instruções aceitam indexação apenas por `X`. Além disso, o `ca65` exige o modificador absoluto `a:` para calcular offsets de estruturas indexadas na WRAM acessível.

```65816
; Errado no 65816 (gera Illegal addressing mode):
; stz a:WeaponStruct::Melee_Frame, y
; dec a:WeaponStruct::Melee_Timer, y

; Correto (ponte via Acumulador A):
lda #$00
sta a:WeaponStruct::Melee_Frame, y

lda a:WeaponStruct::Melee_Timer, y
dec
sta a:WeaponStruct::Melee_Timer, y
```

Substituímos todas as referências `f:` pelo modificador absoluto `a:` e convertemos os comandos `stz` e `dec` indexados por `Y` para operações explícitas passando pelo Acumulador (`lda`, `dec`, `sta`).

Regra de ouro: no 65816, `STA` aceita indexação absoluta por `Y`, mas `STZ` e `DEC` exigem passagem pelo acumulador quando o ponteiro da struct está em `Y`.