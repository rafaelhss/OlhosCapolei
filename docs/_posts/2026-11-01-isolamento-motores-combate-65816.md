---
layout: post
title: "Isolamento Atômico de Motores: Separando Projéteis e Dial-A-Combo no 65816"
date: 2026-11-01
categories: snes 65816
---

Ao desenvolver o sistema de armas do beat 'em up *OlhosCapolei*, tentar gerenciar a física de arremesso de pedras e martelos junto com a cadência de porretadas corpo a corpo da madeira (`WEAPON_ID_WOOD = 3`) na mesma rotina gerava conflitos de estado e travamentos nos temporizadores.

Misturar física parabólica e timers de combo na mesma rotina acopla comportamentos incompatíveis. Como o 65816 opera com estados compartilhados por slot de arma (`WeaponA`, `WeaponB`, `WeaponC`) indexados por `Y`, um item arremessável não deve inicializar nem compartilhar contadores de frames de combo corporal.

```65816
        ; Loop principal executando motores isolados por slot na WRAM
        ldy #.loword(WeaponA)
        jsr UpdateProjectiles      ; Física parabólica (Pedra / Martelo)
        ldy #.loword(WeaponA)
        jsr UpdateMeleeCombo       ; Cadência e Hitbox (Dial-A-Combo da Madeira)
```

Separamos completamente as responsabilidades: o roteador do botão de ataque (`Y_BUTTON`) inspeciona o `Current_Weapon_ID` e despacha armas arremessáveis para `ProcessWeaponAttack` (limpando o inventário imediatamente), enquanto a madeira é enviada para `ProcessMeleeAttack`. No loop principal, `UpdateProjectiles` e `UpdateMeleeCombo` rodam de forma atômica e independente.

Regra de ouro: nunca misture máquinas de estado de projéteis com contadores temporais de golpes corpo a corpo na mesma sub-rotina; isole cada motor e processe os slots sequencialmente.