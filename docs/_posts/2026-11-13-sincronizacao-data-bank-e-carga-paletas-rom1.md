---
layout: post
title: "Sincronização do Data Bank Register (DBR) e Carga de Paletas em ROM1"
date: 2026-11-13
categories: snes 65816
---

Ao mover os assets gráficos (`.vra`) e as paletas (`.pal`) para a `ROM1` (banco `$01`), os sprites perderam suas cores originais ou desapareceram completamente da tela durante a inicialização em `InitDemo`.

No processador 65816, instruções de endereçamento absoluto de 16 bits leem dados a partir do banco apontado pelo registrador `B` (Data Bank Register). Como o boot inicia no banco `$00`, ler gráficos ou paletas localizados em `$018000` sem atualizar `B` fazia a rotina ler código da `ROM0` e enviá-lo como cor para a CGRAM (\$2122), deixando os sprites transparentes ou com cores incorretas.

```65816
; Sincroniza Data Bank (B) com o banco de SpriteData ($01) e restaura para $00
        lda #.bankbyte(SpriteData)
        pha
        plb

        lda #$80
        sta CGADD
        ldx #0
@PalLoop:
        lda a:ColorData, x
        sta CGDATA
        inx
        cpx #$20
        bcc @PalLoop

        lda #$00
        pha
        plb
```

A solução foi garantir no `ResetHandler` o sincronismo inicial do banco com `phk` / `plb` e, durante o `InitDemo`, carregar o `.bankbyte(SpriteData)` no registrador `B` antes de transferir os gráficos e a paleta `ColorData` para a VRAM e CGRAM, restaurando `B` para `$00` imediatamente após o término da carga.