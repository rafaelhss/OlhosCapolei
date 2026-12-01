---
layout: post
title: "Separação de Responsabilidades em Colisão AABB e Dano no 65816"
date: 2026-11-30
categories: snes 65816
---

A rotina `ApplyDamageToHero` misturava leitura de parâmetros na pilha, verificação de estados de invulnerabilidade, cálculos matemáticos de colisão AABB em 16 bits e a lógica de aplicação de dano, hitstun e morte do herói em um único fluxo monolítico com múltiplos saltos condicionais.

Como o ponteiro da struct do inimigo é recebido pela pilha (`lda 3,s`), realizar chamadas `jsr` antes de extrair esse valor deslocaria os offsets da pilha ao empilhar novos endereços de retorno. Além disso, a transição do acumulador para 16 bits (`rep #$20`) durante o teste dos eixos X e Y exige que todos os caminhos de saída (`@Hit` e `@Miss`) restaurem o modo de 8 bits (`sep #$20`) antes de retornar ao fluxo principal.

```65816
    jsr CanHeroTakeDamage
    bcs @Abort                      ; Carry Set = imunidade ou hitbox desligada

    jsr CheckCrabHeroAABB
    bcs @Abort                      ; Carry Set = sem sobreposição (AABB)

    jsr ExecuteHeroHit              ; Colisão confirmada: aplica dano ou morte
```

Refatoramos a rotina em quatro blocos distintos: `ApplyDamageToHero` lê o ponteiro da pilha para o registrador `Y` logo no início e coordena o fluxo; `CanHeroTakeDamage` valida os estados (`STATE_DYING`, `STATE_DEAD`, `HurtTimer` e flags ativas) retornando via Carry; `CheckCrabHeroAABB` isola a matemática de 16 bits e garante o retorno em `.a8`; e `ExecuteHeroHit` executa a subtração saturada de HP, hitstun ou transição para morte.

Regra de ouro: extraia parâmetros da pilha (`lda 3,s`) para registradores de índice (`Y`) na rotina raiz antes de disparar sub-rotinas com `jsr`, evitando desalinhamento de stack pointer.