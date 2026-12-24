; -----------------------------------------------------------------------------
;   File: PPU.s
;   Description: A collection of subroutines for interacting with VRAM, CGRAM,
;   OAMRAM, and the PPU.
; -----------------------------------------------------------------------------

;----- Export ------------------------------------------------------------------
.export     LoadVRAM
.export     LoadCGRAM
.export     UpdateOAMRAM
.export     DrawBG32x32Block
.export     ClearBGRowSpan
;-------------------------------------------------------------------------------

;----- Assembler Directives ----------------------------------------------------
.p816                           ; tell the assembler this is 65816 code
.A8                             ; set accumulator to 8-bit
.I16                            ; set index registers to 16-bit
;-------------------------------------------------------------------------------

;----- Includes ----------------------------------------------------------------
.include "Registers.inc"
.include "GameConstants.inc"
;-------------------------------------------------------------------------------

.segment "CODE"
;-------------------------------------------------------------------------------
;   Load sprite/tile data into VRAM via Hardware DMA (24-bit Safe)
;   Pilha esperada (do topo para a base após JSR):
;     $07-$08: NumBytes (16-bit)
;     $09-$0A: SrcOffset (16-bit .loword)
;     $0B:     SrcBank (8-bit ^Label)
;     $0C-$0D: DestVRAM (16-bit word address)
;-------------------------------------------------------------------------------
.proc   LoadVRAM
        phx                     ; salva SP antigo ($05-$06)
        phd                     ; salva DP antigo ($03-$04)
        tsc
        tcd                     ; DP = SP atual

        NumBytes    = $07
        SrcOffset   = $09
        SrcBank     = $0b
        DestVRAM    = $0c

        ; 1. Configura destino na VRAM
        ldx DestVRAM
        stx VMADDL
        lda #$80                ; Incrementa endereço VRAM após escrita em VMDATAH ($2119)
        sta VMAINC

        ; 2. Configura Canal 0 de DMA (ROM -> VRAM)
        lda #$01                ; Modo 1: 2 registradores ($2118 VMDATAL e $2119 VMDATAH)
        sta DMAP0
        lda #$18                ; Destino B-Bus: $2118 (VMDATAL)
        sta BBAD0

        ldx SrcOffset           ; Offset de 16 bits na ROM
        stx A1T0L
        lda SrcBank             ; Byte de banco de 24 bits ($01, $02, etc.)
        sta A1T0B

        ldx NumBytes            ; Quantidade de bytes a transferir
        stx DAS0L

        ; 3. Dispara transferência DMA instantânea
        lda #$01
        sta MDMAEN

        pld
        plx
        rts
.endproc
;-------------------------------------------------------------------------------

;-------------------------------------------------------------------------------
;   Load color data into CGRAM
;   NumBytes: .byte, SrcPointer: .byte, DestPointer: .addr
;-------------------------------------------------------------------------------
.proc   LoadCGRAM
        phx                     ; save old stack pointer
        ; create frame pointer
        phd                     ; push Direct Register to stack
        tsc                     ; transfer Stack to... (via Accumulator)
        tcd                     ; ...Direct Register.
        ; use constants to access arguments on stack with Direct Addressing
        NumBytes    = $07       ; number of bytes to transfer
        SrcPointer  = $08       ; source address of sprite data
        DestPointer = $0a       ; destination address in VRAM

        ; set CGDRAM destination address
        lda DestPointer         ; get destination address
        sta CGADD               ; set CGRAM destination address

        ldy #$0000              ; set Y to zero, use it as loop counter and offset
CGRAMLoop:
        lda (SrcPointer, S), Y  ; get the color low byte
        sta CGDATA              ; store it in CGRAM
        iny                     ; increase counter/offset
        lda (SrcPointer, S), Y  ; get the color high byte
        sta CGDATA              ; store it in CGRAM
        iny                     ; increase counter/offset
        cpy NumBytes            ; check whether 32/$20 bytes were transfered
        bcc CGRAMLoop           ; if not, continue loop

        ; all done
        pld                     ; restore caller's frame pointer
        plx                     ; restore old stack pointer
        rts
.endproc
;-------------------------------------------------------------------------------

;-------------------------------------------------------------------------------
;   Copies the OAMRAM mirror into OAMRAM
;-------------------------------------------------------------------------------
.proc   UpdateOAMRAM
        phx                     ; save old stack pointer
        ; create frame pointer
        phd                     ; push Direct Register to stack
        tsc                     ; transfer Stack to... (via Accumulator)
        tcd                     ; ...Direct Register.
        ; use constants to access arguments on stack with Direct Addressing
        MirrorAddr  = $07       ; address of the mirror we want to copy

        ; set up DMA channel 0 to transfer data to OAMRAM
        lda #%00000010          ; set DMA channel 0
        sta DMAP0
        lda #$04                ; set destination to OAMDATA
        sta BBAD0
        ldx MirrorAddr          ; get address of OAMRAM mirror
        stx A1T0L               ; set low and high byte of address
        stz A1T0B               ; set bank to zero, since the mirror is in WRAM
        ldx #$0220              ; set the number of bytes to transfer
        stx DAS0L

        lda #$01                ; start DMA transfer
        sta MDMAEN

        ; OAMRAM update is done, restore frame and stack pointer
        pld                     ; restore caller's frame pointer
        plx                     ; restore old stack pointer
        rts
.endproc
;-------------------------------------------------------------------------------

; -----------------------------------------------------------------------------
;   DrawBG32x32Block: Desenha grade 4x4 de tiles a partir de A no endereço X
;   Entrada:
;     A (8-bit)  = Tile inicial
;     X (16-bit) = Endereço VRAM do canto superior-esquerdo
;     z:DP_TEMP_04 (8-bit) = Byte de atributo/paleta do tilemap
; -----------------------------------------------------------------------------
.proc   DrawBG32x32Block
        .a8
        .i16
        sta z:DP_TEMP_00                ; Tile base da linha atual
        stx z:DP_TEMP_02                ; Endereço VRAM atual
        ldy #4                          ; 4 linhas (32px)
@RowLoop:
        ldx z:DP_TEMP_02
        stx VMADDL

        lda z:DP_TEMP_00
        sta VMDATAL
        lda z:DP_TEMP_04
        sta VMDATAH

        lda z:DP_TEMP_00
        inc a
        sta VMDATAL
        lda z:DP_TEMP_04
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #2
        sta VMDATAL
        lda z:DP_TEMP_04
        sta VMDATAH

        lda z:DP_TEMP_00
        clc
        adc #3
        sta VMDATAL
        lda z:DP_TEMP_04
        sta VMDATAH

        ; Próxima linha na folha (+$10) e próxima linha no tilemap (+32)
        lda z:DP_TEMP_00
        clc
        adc #$10
        sta z:DP_TEMP_00

        rep #$20
        .a16
        lda z:DP_TEMP_02
        clc
        adc #32
        sta z:DP_TEMP_02
        sep #$20
        .a8

        dey
        bne @RowLoop
        rts
.endproc
;-------------------------------------------------------------------------------

; -----------------------------------------------------------------------------
;   ClearBGRowSpan: Preenche Y tiles consecutivos no tilemap a partir de X
;   Entrada:
;     X (16-bit) = Endereço VRAM inicial
;     Y (16-bit) = Quantidade de tiles a preencher
;     z:DP_TEMP_00 (8-bit) = Tile ID de preenchimento
;     z:DP_TEMP_01 (8-bit) = Byte de atributo/paleta
; -----------------------------------------------------------------------------
.proc   ClearBGRowSpan
        .a8
        .i16
        stx VMADDL
@Loop:
        lda z:DP_TEMP_00
        sta VMDATAL
        lda z:DP_TEMP_01
        sta VMDATAH
        dey
        bne @Loop
        rts
.endproc
;-------------------------------------------------------------------------------