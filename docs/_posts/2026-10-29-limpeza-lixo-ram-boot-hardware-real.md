---
layout: post
title: "Inicialização de Pool na RAM para Evitar Sprites Fantasmas no Hardware Real (Everdrive)"
date: 2026-10-29
categories: snes 65816
---

Enquanto no emulador Mesen o jogo iniciava limpo, ao testar a ROM no hardware real via Everdrive surgia um artefato gráfico estático no canto superior esquerdo da tela, além de a pedra desaparecer instantaneamente ao ser lançada.

Diferente de emuladores que costumam zerar a memória RAM no boot, o Super Nintendo real liga com resíduos elétricos aleatórios na WRAM. Sem uma limpeza explícita do segmento `BSS` antes de ativar a PPU, os slots de `Projectile_Pool` iniciavam com bytes `Active` diferentes de zero, fazendo o motor OAM desenhar tiles aleatórios nas coordenadas iniciais.

```65816
.proc ClearProjectilePool
        ldx #$0000
@LoopLimpeza:
        lda #0
        sta Projectile_Pool + ProjectileEntity::Active, x
        ; ... zera demais campos da struct ...
        txa
        clc
        adc #7
        tax
        cpx #28
        bcc @LoopLimpeza
        rts
.endproc
```

Implementamos a rotina `ClearProjectilePool` em `Weapon.s` com avanço fixo de bytes para zerar os 4 slots da pool e a invocamos no início da rotina de boot (`_ResetAlign` em `Main.s`), além de reservar um bloco estático isolado de 32 bytes na `BSS` e adicionar um fusível em `DrawProjectiles` para abortar caso o ponteiro OAM atinja `\$0200`.

Todo buffer ou pool de entidades alocado na WRAM precisa ser zerado manualmente durante o reset do console para garantir comportamento idêntico entre emulador e hardware real.