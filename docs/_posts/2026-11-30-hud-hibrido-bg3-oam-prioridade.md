---
layout: post
title: "HUD Híbrido com BG3 (2bpp) e Retratos na OAM no SNES"
date: 2026-11-30
categories: snes 65816
---

Exibir as barras de vida sobre a cabeça de cada inimigo consumia sprites e poluía a tela; o objetivo passou a ser fixar o retrato e a barra de vida do herói (`BOY`) no canto superior esquerdo e os do último inimigo atingido no canto superior direito, sem gastar espaço das duas páginas de sprites (Object Name Tables) no YY-CHR.

No Mode 1 do SNES, o BG3 opera em formato 2bpp (16 bytes por tile) com banco de caracteres (`$210C` / `BG34NBA`) e tilemap (`$2109` / `BG3SC`) independentes dos sprites. Ao configurar `BGMODE` (`$2105`) com `$09` e ligar o bit de prioridade `$20` no byte alto de cada entrada do tilemap (`VMDATAH`), o BG3 permanece fixo (`BG3HOFS = 0`, `BG3VOFS = 0`) na frente dos cenários `BG1` e `BG2`, enquanto os retratos das cabeças são desenhados na OAM respeitando a página de VRAM de cada personagem (`$30` para Página 0 e `$31` para Página 1).

```65816
        lda #$09                        ; Mode 1 + Bit 3 ($08) = BG3 com prioridade
        sta BGMODE
        lda #$50                        ; Tilemap do BG3 em VRAM $5000 (32x32)
        sta BG3SC
        lda #$06                        ; Tiles 2bpp do BG3 em VRAM $6000
        sta BG34NBA
        lda #$17                        ; Ativa OBJ + BG3 + BG2 + BG1 em TM ($212C)
        sta TM
```

Alocamos o tilemap do BG3 em `$5000` e os tiles 2bpp em `$6000` na área livre da VRAM, criamos `UpdateBG3HUD` no VBlank para atualizar os textos e blocos de vida via `HUD_Dirty_Flag` e implementamos `DrawHUDPortraits` na OAM ocultando o retrato e a barra do inimigo assim que ele entra em `STATE_DYING`.

Regra de ouro: no Mode 1 com `BGMODE = $09`, o bit `$20` precisa estar ligado em `VMDATAH` para que os tiles do BG3 apareçam na frente dos cenários e sprites.