---
layout: post
title: "Comparação Sem Sinal de 16 Bits com SBC e BCC no 65816"
date: 2026-11-14
categories: snes 65816
---

Na lógica de perseguição do inimigo (`@WalkRight` e `@WalkLeft`), precisávamos decidir se `X_Pos` era menor ou maior que `Target_Attack_X` em coordenadas de mundo de 16 bits.

No 65816, a flag `Carry` (`C`) atua como empréstimo invertido (*not-borrow*) na subtração. Ao preparar com `sec` e executar `sbc`, se o minuendo (`X_Pos`) for menor que o subtraendo (`Target_Attack_X`), ocorre *borrow* e a flag `C` é zerada (`C = 0`), mesmo que o resultado em complemento de dois pareça negativo ou ultrapasse `32767`. Se `X_Pos >= Target_Attack_X`, não há empréstimo e `C` permanece em `1`.

```65816
        rep #$20
        .a16
        lda a:MeleeCrabStruct::X_Pos, y
        sec
        sbc a:MeleeCrabStruct::Target_Attack_X, y
        bcc @WalkRight          ; C = 0 indica X_Pos < Target_Attack_X
        bra @WalkLeft           ; C = 1 indica X_Pos >= Target_Attack_X
```

Validamos essa lógica com valores concretos (`$007D - $00DA = $FFA3`, limpando `C = 0`) e mantivemos o par `SEC` + `SBC` + `BCC` como padrão para comparações sem sinal de 16 bits em limites de câmera e colisões.