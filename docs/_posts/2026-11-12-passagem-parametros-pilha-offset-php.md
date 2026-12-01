---
layout: post
title: "Offset de Parâmetros na Pilha do 65816 e o Impacto do PHP"
date: 2026-11-12
categories: snes 65816
---

Ao criar a rotina `RespawnEnemy` recebendo o endereço de 16 bits do inimigo pela pilha via `pea`, surgiu uma divergência entre ler o argumento no offset `3, s` ou `$04, s`.

No processador 65816, a pilha cresce para baixo e o Stack Pointer (`S`) aponta sempre para o próximo byte livre. Quando uma sub-rotina é chamada via `jsr`, os 2 bytes do endereço de retorno ocupam `1, s` e `2, s`, deixando o argumento empurrado anteriormente em `3, s`. Se a rotina executar `php` logo na entrada, o registrador de status ocupa 1 byte no topo da pilha (`1, s`) e empurra o argumento para `$04, s`.

```65816
.proc RespawnEnemy
        ; Sem PHP antes da leitura, o argumento de 16-bit permanece em 3,s:
        rep #$20
        .a16
        lda 3, s        ; Lê o ponteiro da struct do inimigo
        tay             ; Restaura o endereço em Y
        sep #$20
        .a8
```

Removemos o `php` inicial da rotina `RespawnEnemy` para manter a convenção de leitura direta em `3, s` já adotada no projeto, transferindo o ponteiro recuperado para `Y` e, posteriormente, via `tyx` para chamar `SetupDefaultMeleeStats`.

Regra de ouro: se você evitar empurrar bytes (`php` ou `pha`) antes de ler a pilha, o primeiro parâmetro de 16 bits passado antes de um `jsr` estará sempre acessível em `3, s`.