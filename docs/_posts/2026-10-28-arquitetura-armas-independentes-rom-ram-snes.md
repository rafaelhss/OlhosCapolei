---
layout: post
title: "Arquitetura de Armas Independentes e Separação ROM vs. RAM no SNES"
date: 2026-10-28
categories: snes 65816
---

Para suportar dezenas de armas brancas e de projétil sem estourar a VRAM com sprites duplicados do herói, criamos o subsistema `Weapon.s`. Durante a implementação, surgiram erros de segmento `RODATA` ausente no linker, variação aleatória no tile da arma caída no chão e corrupção de registradores que fazia todos os sprites da tela sumirem.

O linker do projeto mapeia apenas `CODE` e `BSS` para preservar a compatibilidade com o Everdrive. Na rotina `GetWeaponData`, transferir o ID multiplicado para `Y` via `tay` no modo `.i16` carregava lixo no byte alto do índice, fazendo a leitura apontar para endereços errados. Por fim, o processador 65816 não suporta indexação absoluta por `Y` (`lda tabela, y`), e sobrescrever o registrador `X` sem preservá-lo destruía o ponteiro cumulativo da `OAMMIRROR`.

```65816
rep #$20                ; Abre 16 bits para zerar o byte alto antes do TAY
.a16
lda z:$00
and #$00FF
asl a                   ; Multiplica o ID por 6 com segurança
sta z:$02
asl a
clc
adc z:$02
tay
sep #$20
.a8
```

Alocamos a `Weapon_Data_Table` estática diretamente no segmento `"CODE"` (ROM) e apenas os estados mutáveis (`Ground_Weapon` e `Projectile_Pool`) no segmento `"BSS"` (RAM). Limpamos o byte alto com `and #$00FF` antes do `tay` e isolamos o registrador `X` exclusivamente para a OAM enquanto `Y` varre a RAM via Direct Page (`$04`).