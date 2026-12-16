---
layout: post
title: "Luzes de Rave no Super Nintendo: Color Math, Fixed Color e Conflitos com HDMA em 65816"
date: 2026-12-14
categories: snes 65816 ColorMath
---

# Luzes de Rave no Super Nintendo: Color Math, Fixed Color e Conflitos com HDMA em 65816

Durante o desenvolvimento da luta contra o chefe da Fase 1 de **OlhosCapolei**, surgiu o desafio de recriar a estética psicodélica de uma pista de rave — inspirada nas animações clássicas de *Frightened Boy* (Rathergood) — onde o ambiente inteiro pulsa com cores vibrantes sem prejudicar a leitura das hitboxes e dos personagens.

Em vez de gastar camadas extras de *Background* (BG) ou consumir preciosos tiles da VRAM, a solução ideal no hardware do Super Nintendo é usar o circuito nativo de **Color Math** somando uma **Fixed Color** translúcida por cima da tela.

---

## 1. Como funciona o Color Math na PPU do SNES

A PPU do Super Nintendo possui dois barramentos internos de renderização: a **Main Screen** (tela principal) e a **Sub Screen** (sub-tela). O hardware consegue somar ou subtrair as cores dessas duas telas pixel a pixel antes de enviar o sinal final para a TV.

Quando não queremos gastar uma camada inteira de BG na Sub Screen apenas para tintar a tela, podemos instruir a PPU a usar a **Fixed Color** — uma cor RGB555 global armazenada internamente em um registrador dedicado.

Para configurar esse efeito, manipulamos três registradores mapeados em memória:

| Registrador | Endereço | Função no Efeito de Rave |
| :--- | :--- | :--- |
| **`CGSWSEL`** | `$2130` | Seleciona a origem da Sub Screen (`$00` = usa a *Fixed Color* em toda a tela; `$30` = desliga o Color Math). |
| **`CGADSUB`** | `$2131` | Define a operação matemática e quais camadas são afetadas (`$7F` = Adição + *Half Color Math* sobre BG1, BG2, BG3, OBJ e Backdrop). |
| **`COLDATA`** | `$2132` | Define os canais Vermelho, Verde e Azul (0 a 31 cada) da *Fixed Color*. |

### A importância do *Half Color Math* (`Bit 6` de `$2131`)
Se apenas somarmos uma cor neon (como magenta `R=28, G=0, B=28`) diretamente aos pixels do cenário, os tons claros estouram rapidamente para o branco puro (`31, 31, 31`), cegando o jogador.

Ao ativar o **Bit 6 (`$40`)** de `CGADSUB` (`$7F = %01111111`), a PPU divide o resultado da soma por 2 (`(Pixel + FixedColor) / 2`). Isso cria o efeito exato de um **filtro de luz translúcido** de pista de dança: as cores ficam vibrantes, mas todos os contornos dos personagens e do cenário permanecem 100% legíveis.

### Escrevendo os 3 canais em `COLDATA` (`$2132`)
Diferente da CGRAM, o registrador `COLDATA` não recebe uma palavra de 15 bits de uma só vez. Ele usa os 3 bits mais significativos como máscara de seleção de canal e os 5 bits inferiores (`0..31`) para a intensidade:

* **`$20 | R`** (`%001_ccccc`): Atualiza o canal Vermelho.
* **`$40 | G`** (`%010_ccccc`): Atualiza o canal Verde.
* **`$80 | B`** (`%100_ccccc`): Atualiza o canal Azul.

---

## 2. O Conflito Oculto: `COLDATA` vs. HDMA de Degradê

Na arquitetura de **OlhosCapolei**, a rotina `ApplyEffectsHDMA` já utilizava o **Canal 6 do HDMA** escrevendo diretamente em `$2132` (`COLDATA`) linha por linha para gerar um degradê suave de iluminação no céu e na rua.

Se a rotina da rave alterasse `COLDATA` durante o *V-Blank*, assim que a PPU começasse a desenhar a scanline 0, o Canal 6 do HDMA sobrescreveria o registrador com a tabela de degradê — apagando instantaneamente a luz da rave.

A solução foi criar uma chave de estado na WRAM (`Rave_Mode_Active`) e condicionar o disparo dos canais de HDMA no `Effects.s`:

```ca65
.proc ApplyEffectsHDMA
        php
        sep #\$20
        rep #\$10
        .a8
        .i16

        stz HDMAEN                      ; Desliga HDMA antes de reconfigurar

        lda Rave_Mode_Active
        bne @SkipGradientHDMA           ; Se a Rave está ativa, não configura o Canal 6!

        ; --- CANAL 6: DEGRADÊ DE COR (\$2132 - COLDATA) ---
        lda #\$00
        sta DMAP6
        lda #\$32
        sta BBAD6
        ldx #.loword(HDMA_Gradient_Table)
        stx A1T6L
        lda #^HDMA_Gradient_Table
        sta A1T6B

@SkipGradientHDMA:
        ; --- CANAL 7: PERSPECTIVA 2.5D DO CHÃO (\$210D - BG1HOFS) ---
        lda #\$02
        sta DMAP7
        lda #\$0D
        sta BBAD7
        ldx #.loword(HDMA_Floor_Table)
        stx A1T7L
        stz A1T7B

        ; Liga Canal 7 (Chão 2.5D) e, apenas se Rave estiver desligada, Canal 6 (Degradê)
        lda Rave_Mode_Active
        bne @OnlyFloorHDMA
        lda #\$C0                        ; Bits 7 e 6 ligados
        sta HDMAEN
        bra @DoneHDMA
@OnlyFloorHDMA:
        lda #\$80                        ; Apenas Bit 7 ligado (mantém chão 2.5D intacto!)
        sta HDMAEN
@DoneHDMA:
        plp
        rts
.endproc
```

Com isso, o **Canal 7** (responsável pela paralaxe 2.5D do asfalto) continua rodando normalmente durante a rave, enquanto o Canal 6 cede o controle exclusivo do `$2132` para o efeito estroboscópico.

---

## 3. Implementação da Rotina de Rave (`UpdateRaveColorMath`)

Para manter o efeito sincronizado com o ritmo da música sem causar desconforto visual de 60 trocas por segundo, usamos um divisor de frames (`Rave_Timer`) que avança o índice da paleta neon a cada **8 frames** (~7,5 batidas por segundo), reaplicando a cor atual em todo *V-Blank*:

```ca65
.segment "RODATA"
; Tabela de cores RGB555 (5 bits por canal: 0..31) estilo luz de boate
Rave_Colors_Table:
        ;      R,   G,   B
        .byte 28,  0, 28        ; Rosa choque / Magenta
        .byte  0, 26, 28        ; Ciano elétrico
        .byte  8, 28,  4        ; Verde neon
        .byte 28, 22,  0        ; Amarelo strobe
        .byte 14,  0, 30        ; Roxo ultravioleta
        .byte 28,  6,  0        ; Laranja quente
RAVE_COLOR_COUNT = 6

.segment "CODE"
.proc UpdateRaveColorMath
        php
        sep #\$20
        rep #\$10
        .a8
        .i16

        lda Rave_Mode_Active
        beq @DisableRave

        ; Configura Color Math: Half-Add + Fixed Color em BG1, BG2, BG3, OBJ e Backdrop
        stz CGSWSEL             ; \$2130 = \$00 (Fixed Color habilitada em toda a tela)
        lda #\$7F                ; \$2131 = %01111111 (Add + Half + Todas as camadas)
        sta CGADSUB

        ; Controla a velocidade da batida (avança índice a cada 8 frames)
        inc Rave_Timer
        lda Rave_Timer
        and #%00000111
        bne @ApplyCurrentColor

        ; Avança o índice de cor (0..5)
        lda Rave_Color_Idx
        inc a
        cmp #RAVE_COLOR_COUNT
        bcc @StoreIdx
        lda #0
@StoreIdx:
        sta Rave_Color_Idx

@ApplyCurrentColor:
        ; Calcula X = Rave_Color_Idx * 3 em 16-bit seguro
        rep #\$20
        .a16
        lda Rave_Color_Idx
        and #\$00FF
        sta TempWord0
        asl a
        clc
        adc TempWord0
        tax
        sep #\$20
        .a8

        lda f:Rave_Colors_Table, x
        ora #\$20                ; Seleciona canal Vermelho (%00100000)
        sta COLDATA

        lda f:Rave_Colors_Table+1, x
        ora #\$40                ; Seleciona canal Verde (%01000000)
        sta COLDATA

        lda f:Rave_Colors_Table+2, x
        ora #\$80                ; Seleciona canal Azul (%10000000)
        sta COLDATA

        plp
        rts

@DisableRave:
        lda #\$30                ; Restaura estado padrão (Color Math desligado)
        sta CGSWSEL
        stz CGADSUB
        lda #\$E0                ; Zera Fixed Color (R=0, G=0, B=0)
        sta COLDATA
        plp
        rts
.endproc
```

---

## 4. Lições de Hardware e Boas Práticas no `NMIHandler`

Durante a integração desse efeito no `Main.s`, dois cuidados críticos de arquitetura do 65816 se destacaram para evitar travamentos e corrupção de estado:

1. **Preservação completa dos registradores no NMI:** Como a interrupção *NMI* pode disparar a qualquer momento se um frame ultrapassar 100% de tempo de CPU (por exemplo, durante ondas com muitos sprites na tela), o `NMIHandler` precisa salvar e restaurar `A`, `X` e `Y` em **16 bits completos** (`rep #$30` seguido de `pha`, `phx`, `phy`) antes de alternar para `.a8`.
2. **Ordem de execução no V-Blank:** Todas as transferências pesadas de VRAM (como atualizações de *tilemap* do HUD e avisos na BG3) devem rodar **antes** de `ApplyEffectsHDMA` e `UpdateRaveColorMath`. Ligar canais de HDMA cedo demais no *V-Blank* pode gerar contenção de barramento caso alguma escrita de VRAM ultrapasse o início do quadro ativo.

Com a flag `Rave_Mode_Active` isolada na WRAM, o mesmo efeito serve tanto para ambientar a arena do chefe quanto para disparar o clímax do ataque especial do protagonista sem custo adicional de VRAM.

