---
layout: post
title: "Integrando Áudio e Efeitos Sonoros no Super Nintendo (65816 + SPC700) com `ca65`, CMake e SNESMOD"
date: 2026-12-06
categories: snes 65816 SPC700
---

# Integrando Áudio e Efeitos Sonoros no Super Nintendo (65816 + SPC700) com `ca65`, CMake e SNESMOD

Implementar áudio no Super Nintendo (SNES) é muito diferente de programar som em plataformas modernas ou mesmo no NES/Mega Drive. No SNES, a CPU principal (**Ricoh 5A22 / 65816**) não possui acesso direto ao chip de som (**Sony S-DSP**) nem aos 64 KB de memória de áudio (**ARAM**). Toda comunicação acontece de forma assíncrona através de um segundo processador independente de 8 bits — o **Sony SPC700** — usando apenas quatro portas de I/O mapeadas em memória (`$2140` a `$2143`).

Neste artigo técnico, documentamos o passo a passo completo, todas as armadilhas reais de hardware/toolchain (incluindo bugs que só aparecem no console original e em flashcarts como SD2SNES/FXPak) e as soluções definitivas que aplicamos no projeto **`OlhosCapolei`** para colocar 6 efeitos sonoros em formato BRR tocando sem falhas usando o driver **SNESMOD** (fork adaptado para `ca65` por `nesdoug`) em um ambiente **Ubuntu Linux + CMake + `ca65`/`ld65`**.

---

## 1. Arquitetura de Áudio no SNES e o Papel do SNESMOD

Antes de tocar em código, é essencial entender a divisão de responsabilidades entre os dois processadores do console:

1. **CPU Principal (65816):** Executa a lógica do jogo, lê controles, atualiza sprites (OAM) e **envia o código compilado do driver de som** para a ARAM durante o boot através do protocolo IPL (*Initial Program Loader*) embutido na ROM interna do SPC700.
2. **Coprocessador SPC700 + S-DSP:** Executa o driver de áudio (`snesmod_driver.bin`) de forma autônoma, mixa até 8 vozes simultâneas decodificando amostras comprimidas em **BRR (Bit Rate Reduction)** e responde aos comandos enviados pela CPU principal via `$2140–$2143`.

### Por que escolhemos o SNESMOD (`nesdoug/SNES_14_SNESMOD`)?

O SNESMOD original (criado por *mukunda-*) permite reproduzir módulos tracker (`.it` / `.xm`) e efeitos sonoros residentes na ARAM. O fork mantido por Doug Fraker (`nesdoug`) adapta a interface 65816 diretamente para o assembler **`ca65`** e adiciona suporte dedicado para disparo de efeitos sonoros (`spcLoadEffect`, `spcFxParams` e `spcEffect`).

---

## 2. Preparando o Ambiente no Ubuntu Linux

```bash
sudo apt update
sudo apt install -y ffmpeg golang-go g++ git wget wine64
```

* **`ffmpeg`:** Padroniza os arquivos `.wav` brutos para Mono, 16-bit PCM e 16 kHz.
* **`golang-go`:** Compila a versão moderna em Go do conversor `smconv` (do repositório `mukunda-/snesmod`).
* **`wine64` + OpenMPT Portable:** Permite rodar o **OpenMPT** (tracker oficial para montar o arquivo `.it` que agrupa os samples).

### Compilando o `smconv` e extraindo o driver SNESMOD

```bash
mkdir -p Sound_Tools && cd Sound_Tools

# 1. Clona o driver adaptado para ca65
git clone https://github.com

# 2. Clona e compila o conversor smconv (em Go)
git clone https://github.com
cd snesmod/smconv
go build -o ../../../smconv .
cd ../../..
chmod +x ./smconv
```

> **⚠️ Pegadinha #1: Cuidado com os arquivos `.asm` do repositório!**
> No repositório `SNES_14_SNESMOD`:
> * `SNESMOD/spc-ca65.asm` (ou `spc-65c02.asm`) é apenas um arquivo de **macros** para escrever código SPC700 nativo — **não é o driver 65816!**
> * `MUSIC/snesmod_ca65.asm` é o código 65816 real (`spcBoot`, `spcSetBank`, `spcLoad`, `spcLoadEffect`, `spcEffect`, `spcFxParams`, `spcProcess`). Como nosso CMake compila apenas fontes `.s`, renomeamos esse arquivo para **`src/spc-ca65.s`** e movemos `snesmod_driver.bin` para `assets/sons/`.

---

## 3. Padronização dos `.wav` e Montagem no OpenMPT

O S-DSP do SNES decodifica amostras em blocos BRR de 16 samples. Taxas de **16 kHz em Mono** oferecem excelente fidelidade sem esgotar os 64 KB de ARAM.

```bash
mkdir -p assets/sfx_clean
for f in sfx_water_shot sfx_toing sfx_stone_hit sfx_wood_hit sfx_iron_hit sfx_lightsaber_swoosh; do
    ffmpeg -y -i "assets/raw_sfx/\${f}.wav" -ac 1 -ar 16000 -sample_fmt s16 "assets/sfx_clean/\${f}.wav"
done
```

### Configuração Crítica no OpenMPT (`soundbank.it`)

1. **Desativar a compressão interna do `.it`:** Em `View -> Setup -> Advanced`, defina `ITCompressionMono` e `ITCompressionStereo` como **`0`**.
2. **Regra do Slot 01 Vazio + Slots 02 a 07:** Crie os novos slots clicando no ícone de **"Folha com nota musical" (`Insert`)** antes de abrir cada `.wav`. Deixe o **`Sample 1`** vazio (`EMPTY`) e carregue os 6 efeitos nos slots **`Sample 2` a `Sample 7`** (`16-bit mono`, `16000 Hz`, `Default Volume = 64`, `Global Volume = 64`, `Loop Type = Off`).
3. **⚠️ Pegadinha #2: O `smconv` em Go descarta samples não referenciados no Pattern!**
   * Se o `Pattern 0` ficar vazio, o `smconv` otimiza o arquivo e zera os ponteiros dos samples.
   * **Solução:** Na aba **Patterns** (`Pattern 0`), ative o botão de gravação (**lápis azul** / `Espaço`), ajuste `Octave: 5` e insira uma nota **`C-5`** (tecla `Q`) com volume **`v00`** (mudo, para não tocar nada se o sequenciador rodar) para cada sample (`02` a `07`) nas linhas `0` a `5` do `Channel 1`.

```bash
./smconv -s -o ../OlhosCapolei/assets/sons/soundbank ../OlhosCapolei/assets/sons/soundbank.it
```
## 4. Mapa de Memória (`MemoryMap.cfg`) e Alocação de Bancos

> **⚠️ Pegadinha #3: Colisão na Zero Page causando "pisca-pisca" frenético nos sprites!**
> Alocar o segmento `ZEROPAGE` do SNESMOD em `$000000` colidiu com variáveis temporárias (`$00–$1F`) usadas pelas rotinas de OAM do jogo, fazendo os sprites piscarem aleatoriamente.
> **Solução:** Isolar a `ZEROPAGE` do áudio no final da página zero (**`$0000E0` a `$0000FF`**).

### `MemoryMap.cfg` Finalizado (LoROM)

```ld65
MEMORY {
    WRAMPAGE: start = $000000, size = $0000E0, type = rw;
    ZEROPAGE: start = $0000E0, size = $000020, type = rw;
    GAMERAM:  start = $000100, size = $001F00, type = rw;

    ROM0:     start = $008000, size = $007FC0, fill = yes, fillval = $00, type = ro;
    HEADER:   start = $00FFC0, size = $000024, fill = yes, fillval = $00, type = ro;
    VECTOR:   start = $00FFE4, size = $00001C, fill = yes, fillval = $00, type = ro;

    ROM1:     start = $018000, size = $008000, fill = yes, fillval = $00, type = ro;
    ROM2:     start = $028000, size = $008000, fill = yes, fillval = $00, type = ro;
    ROM3:     start = $038000, size = $008000, fill = yes, fillval = $00, type = ro;
    ROM_REST: start = $048000, size = $060000, fill = yes, fillval = $00, type = ro;
}

SEGMENTS {
    ZEROPAGE:   load = ZEROPAGE, type = zp;
    BSS:        load = GAMERAM,  type = bss, align = $100;

    CODE:       load = ROM0,     type = ro;
    RODATA:     load = ROM0,     type = ro;
    HEADER:     load = HEADER,   type = ro;
    VECTOR:     load = VECTOR,   type = ro;

    SPRITEDATA: load = ROM1,     type = ro;
    BGDATA:     load = ROM1,     type = ro;
    STAGEDATA:  load = ROM2,     type = ro;
    AUDIODATA:  load = ROM3,     type = ro, optional = yes;
}
```

### Ordem dos Binários em `assets/AudioData.s`

> **⚠️ Pegadinha #4: `SOUNDBANK_DATA` deve começar exatamente em `$03:8000`!**
> Os ponteiros internos gerados pelo `smconv` partem de `$8000`. Se `snesmod_driver.bin` vier antes, os endereços ficam deslocados e travam o handshake IPL.

```ca65
.p816
.a8
.i16

.export SNESMOD_SPC, SNESMOD_SPC_END
.export SOUNDBANK_DATA

.segment "AUDIODATA"

SOUNDBANK_DATA:
    .incbin "sons/soundbank.smbank"

SNESMOD_SPC:
    .incbin "sons/snesmod_driver.bin"
SNESMOD_SPC_END:
```

*(No topo de `src/spc-ca65.s`, adicione `.import SNESMOD_SPC, SNESMOD_SPC_END`).*

---

## 5. Descobertas Críticas no Hardware Real (SD2SNES / FXPak / Console Original)

Fazer o áudio tocar no emulador (Mesen) é apenas metade da batalha. No console real, enfrentamos quatro armadilhas físicas que exigiram ajustes específicos:

1. **Lixo de WRAM vindo do menu de Flashcarts:** Emuladores inicializam a WRAM com `\$00`. No console real com flashcart, a WRAM vem suja de fábrica/menu — fazendo a flag `Audio_Initialized` nascer `!= 0` e pular o `spcBoot` inteiro! **Solução:** Zerar `\$0000–\$1EFF` logo após `txs` no `ResetHandler`.
2. **Flip-flop de 9 bits do registrador `REG_OPVCT` (`\$213D`):** O `spc-ca65.s` original lia `\$213D` apenas uma vez, deixando o flip-flop interno do PPU real travado no byte alto. Como nossa `spcProcessMessages` despacha 1 mensagem atômica por frame sem loop de scanline, eliminamos completamente a dependência de `\$213D`.
3. **S-DSP Muted (`MVOL = 0`) no boot:** No console real, o S-DSP só destrava o volume master (`MVOL_L`/`MVOL_R`) quando `spcPlay` inicia um pattern. Por isso, iniciamos `Pattern 0` (com volume `0`), aguardamos ~32 ms para o S-DSP limpar o buffer de Echo na ARAM e chamamos `spcStop` para evitar que o pattern dê loop após ~10 segundos.
4. **⚠️ Pegadinha #5: O Mistério do Offset `+\$60` (96 bytes) e o FIFO de 48 Bytes!**
   * O `spc-ca65.s` original declara um buffer circular `spc_fifo` de 256 bytes, mas cada comando ocupa **3 bytes** (`256` não é divisível por `3`, causando desalinhamento no wrap-around).
   * Além disso, descobrimos via Memory Viewer que sempre que os ponteiros `spc_fread`/`spc_fwrite` cruzavam o offset **`+\$60` (`96` bytes)** dentro da `BSS`, o jogo sobrescrevia aquela região da WRAM com dados de gameplay — corrompendo o comando lido pelo SPC700 após ~13 a 32 disparos!
   * **Solução Definitiva:** Reduzir `spc_fifo` para **48 bytes (`16 * 3` bytes, índices `\$00` a `\$2D`)** com wrap-around exato em `48`, mantendo toda a fila 100% dentro da zona segura abaixo de `\$60` e rotacionando as 8 vozes do DSP (`0..7`) a cada disparo!

## 6. Implementação Final da Camada de Áudio (`Audio.inc` e `Audio.s`)

### `src/Audio.inc`

```ca65
; ============================================================================
; Audio.inc - Constantes e API de Audio (SNESMOD) para OlhosCapolei
; ============================================================================

SFX_WATER_SHOT        = 0
SFX_TOING             = 1
SFX_STONE_HIT         = 2
SFX_WOOD_HIT          = 3
SFX_IRON_HIT          = 4
SFX_LIGHTSABER_SWOOSH = 5

.global InitAudio
.global PlaySFX
.global UpdateAudio
```

### `src/Audio.s`

```ca65
.p816
.a8
.i16

.include "Audio.inc"

.import spcBoot
.import spcSetBank
.import spcLoad
.import spcPlay
.import spcStop
.import spcSetModuleVolume
.import spcLoadEffect
.import spcEffect
.import spcFxParams
.import spcGlobalVolume
.import spcProcess
.import spcFlush

.import SOUNDBANK_DATA

SFX_DEFAULT_PITCH  = 36     ; C5 (16000 Hz original do OpenMPT)
SFX_DEFAULT_VOLUME = 15     ; Volume maximo do canal SFX (0-15)

.segment "BSS"
Audio_Initialized: .res 1
SFX_Channel_Next:  .res 1

.segment "CODE"

; ----------------------------------------------------------------------------
; InitAudio (Blindado para Hardware Real SNES + Flashcarts)
; ----------------------------------------------------------------------------
.proc InitAudio
    php
    phb
    phd
    sep #\$20
    rep #\$10
    .a8
    .i16

    pea \$0000
    pld                     ; Garante Direct Page (D) = \$0000

    lda #\$00
    pha
    plb                     ; Garante DBR = \$00 para portas \$2140-\$2143

    lda Audio_Initialized
    bne @AlreadyInitialized

    jsr spcBoot

    lda #^SOUNDBANK_DATA
    jsr spcSetBank

    ; 1. Carrega modulo 0 para inicializar DIR e DSP no SPC700 real
    ldx #0
    jsr spcLoad

    ldx #\$1000
@WaitAfterLoad:
    dex
    bne @WaitAfterLoad

    ; 2. Carrega os 6 SFX reais (indices 1..6 a partir de SB_SRCTABLE \$8184)
    ldx #1                  ; \$84D0 -> SFX_WATER_SHOT (ID 0)
    jsr spcLoadEffect
    ldx #2                  ; \$8EAC -> SFX_TOING (ID 1)
    jsr spcLoadEffect
    ldx #3                  ; \$9CC0 -> SFX_STONE_HIT (ID 2)
    jsr spcLoadEffect
    ldx #4                  ; \$A58E -> SFX_WOOD_HIT (ID 3)
    jsr spcLoadEffect
    ldx #5                  ; \$ABE6 -> SFX_IRON_HIT (ID 4)
    jsr spcLoadEffect
    ldx #6                  ; \$B838 -> SFX_LIGHTSABER_SWOOSH (ID 5)
    jsr spcLoadEffect

    ldx #\$2000
@WaitAfterSFX:
    dex
    bne @WaitAfterSFX

    ; 3. Destrava MVOL no S-DSP real iniciando Pattern 0 e parando em seguida
    lda #0
    jsr spcSetModuleVolume
    lda #0
    jsr spcPlay
    jsr spcFlush

    ldx #\$FFFF
@WaitDSPReady:
    dex
    bne @WaitDSPReady

    jsr spcStop
    jsr spcFlush

    ; 4. Aplica volume global maximo (0-127)
    lda #127
    jsr spcGlobalVolume
    jsr spcFlush

    stz SFX_Channel_Next
    lda #1
    sta Audio_Initialized

@AlreadyInitialized:
    pld
    plb
    plp
    rts
.endproc

; ----------------------------------------------------------------------------
; PlaySFX
; Drena a fila pendente, rotaciona o canal DSP (0..7) e dispara o SFX.
; Entrada: A (8-bit) = ID do SFX (0 a 5)
; ----------------------------------------------------------------------------
.proc PlaySFX
    php
    phb
    phx
    phy
    phd

    sep #\$20
    rep #\$10
    .a8
    .i16

    pea \$0000
    pld

    pha
    lda #\$00
    pha
    plb

    lda Audio_Initialized
    beq @SkipSFX

    jsr spcProcess          ; Drena mensagem anterior antes de enfileirar nova

    lda SFX_Channel_Next    ; Rotaciona voz DSP (0..7) para nunca prender canal
    and #\$07
    tax
    inc SFX_Channel_Next
    lda #7                  ; Pan central (7)
    jsr spcFxParams

    pla
    and #\$0F
    tax                     ; X = SFX ID (0..5)
    lda #SFX_DEFAULT_VOLUME ; A = volume (15)
    ldy #SFX_DEFAULT_PITCH  ; Y = pitch (36 = C5)
    jsr spcEffect
    bra @Done

@SkipSFX:
    pla

@Done:
    pld
    ply
    plx
    plb
    plp
    rts
.endproc

; ----------------------------------------------------------------------------
; UpdateAudio (1x por frame no GameLoop)
; ----------------------------------------------------------------------------
.proc UpdateAudio
    php
    phb
    phd
    sep #\$20
    rep #\$10
    .a8
    .i16

    pea \$0000
    pld

    lda #\$00
    pha
    plb

    lda Audio_Initialized
    beq @SkipUpdate

    jsr spcProcess

@SkipUpdate:
    pld
    plb
    plp
    rts
.endproc
```
## 7. Ajustes Essenciais no `src/spc-ca65.s` (FIFO de 48 Bytes)

Para aplicar o buffer circular alinhado em **48 bytes (`16 * 3` bytes, sempre `< $60`)**, altere a declaração na `BSS` e as rotinas `QueueMessage`, `spcFlush` e `spcProcessMessages` no `src/spc-ca65.s`:

```ca65
.segment "BSS"
spc_fifo:	.res 48		; 48-byte aligned command fifo (16 * 3 bytes, < $60)

; ... na secao CODE ...

QueueMessage:
	php
	sei
	sep	#10h
	.i8
	pha
	ldx	spc_fwrite
	inx
	inx
	inx
	cpx	#48
	bne	:+
	ldx	#0
:	cpx	spc_fread
	beq	@fifo_full

	ldx	spc_fwrite
	pla
	sta	spc_fifo, x
	inx
	lda	spc1
	sta	spc_fifo, x
	inx
	lda	spc1+1
	sta	spc_fifo, x
	inx
	cpx	#48
	bne	:+
	ldx	#0
:	stx	spc_fwrite
	plp
	.i16
	rts

@fifo_full:
	pla
	plp
	.i16
	rts

spcFlush:
	rep	#10h
	.i16
	ldx	#$0400
@flush_loop:
	lda	spc_fread
	cmp	spc_fwrite
	beq	@exit
	phx
	jsr	spcProcessMessages
	plx
	dex
	bne	@flush_loop
@exit:
	rts

spcProcess:
spcProcessMessages:
	sep	#10h
	.i8
	lda	spc_fwrite
	cmp	spc_fread
	beq	@exit

	lda	spc_v
	cmp	REG_APUI01
	bne	@exit

	ldx	spc_fread
	lda	spc_fifo, x
	sta	REG_APUI00
	sta	spc_pr+0
	inx
	lda	spc_fifo, x
	sta	REG_APUI02
	sta	spc_pr+2
	inx
	lda	spc_fifo, x
	sta	REG_APUI03
	sta	spc_pr+3
	inx
	cpx	#48
	bne	:+
	ldx	#0
:	stx	spc_fread

	lda	spc_v
	eor	#80h
	sta	spc_v
	sta	REG_APUI01
	sta	spc_pr+1

@exit:
	rep	#10h
	.i16
	rts
```

---

## 8. Integração no Pipeline do Jogo (`Main.s`, `Init.s` e Gameplay)

1. **`src/Main.s` (`ResetHandler`):** Limpe a WRAM baixa (`\$0000–\$1EFF`) logo após `txs` para eliminar lixo de flashcarts na `BSS`. No `GameLoop`, chame `jsr UpdateAudio` logo após `ReadJoypad1`.
2. **`src/Game/Init.s` (`InitDemo`):** Desative `NMITIMEN` (`stz NMITIMEN`) e ative o *Forced Blank* (`INIDISP = \$80`) no início da transição, chamando `jsr InitAudio` antes de reativar a tela e o NMI (`\$81`).
3. **Disparo nos Eventos (`Weapon2.s`, `Collision.s`, etc.):** Garanta `.a8` (`sep #\$20`), carregue a constante desejada (`SFX_WATER_SHOT`, `SFX_STONE_HIT`, etc.) em `A` e chame `jsr PlaySFX`.

---

## Resumo de Ocupação Final da ROM (`OlhosCapolei.smc`)

| Banco / Segmento | Endereço | Ocupação | Livre |
| :--- | :--- | :--- | :--- |
| **`ZEROPAGE`** | `\$00:00E0` | 15 bytes | 17 bytes |
| **`ROM0` (`CODE`/`RODATA`)** | `\$00:8000` | 15.635 bytes (47,7%) | 17.133 bytes |
| **`ROM1` (`SPRITEDATA`)** | `\$01:8000` | 16.418 bytes (50,1%) | 16.350 bytes |
| **`ROM3` (`AUDIODATA`)** | `\$03:8000` | 22.361 bytes (68,2%) | 10.407 bytes |

Com apenas **68,2% do banco `\$03`** utilizado e menos de **22 KB de ARAM** ocupados no SPC700, o jogo opera de forma idêntica no emulador e no console real, mantendo mais de 40 KB livres na ARAM para uma futura trilha sonora completa em `.it`.

