.import SNESMOD_SPC, SNESMOD_SPC_END
;*
;* Copyright 2009 Mukunda Johnson (mukunda.com)
;* 
;* This file is part of SNESMOD - https://mukunda.com
;*
;* See LICENSING.txt
;*
;modified doug fraker, 2022.2
; all jsr rts
; all expect a8 i16

.export spcBoot
.export spcSetBank
.export spcLoad
.export spcPlay
.export spcStop
.export spcReadStatus
.export spcReadPosition
.export spcGetCues

.export spcSetModuleVolume
.export spcFadeModuleVolume
.export spcLoadEffect
.export spcEffect
.export spcFxParams
.export spcClone

.export spcFlush
.export spcProcess

.export spcGlobalVolume

;----------------------------------------------------------------------
; soundbank defs
;----------------------------------------------------------------------

.ifdef HIROM
SB_SAMPCOUNT	=0000h
SB_MODCOUNT	=0002h
SB_MODTABLE	=0004h
SB_SRCTABLE	=0184h
.else
SB_SAMPCOUNT	=8000h
SB_MODCOUNT	=8002h
SB_MODTABLE	=8004h
SB_SRCTABLE	=8184h
.endif

;----------------------------------------------------------------------
; spc commands
;----------------------------------------------------------------------

CMD_LOAD	=00h
CMD_LOADE	=01h
CMD_VOL		=02h
CMD_PLAY	=03h
CMD_STOP	=04h
CMD_MVOL	=05h
CMD_FADE	=06h
CMD_CLONE	=07h
CMD_FX		=08h
CMD_FX2		=09h
CMD_SSIZE	=0Ah

REG_APUI00	=$2140
REG_APUI01	=$2141
REG_APUI02	=$2142
REG_APUI03	=$2143
REG_OPVCT	=$213D
REG_SLHV	=$2137

PROCESS_TIME = 5
INIT_DATACOPY =13

;======================================================================
.segment "ZEROPAGE"
;======================================================================

spc_ptr:	.res 3
spc_v:		.res 1
spc_bank:	.res 1

spc1:		.res 2
spc2:		.res 2

spc_fread:	.res 1
spc_fwrite:	.res 1

spc_pr:		.res 4

;======================================================================
.segment "BSS"
;======================================================================
spc_fifo:	.res 48		; 48-byte aligned command fifo (16 * 3 bytes, < $60!)
spc_sfx_next:	.res 1
spc_q:		.res 1

digi_init:	.res 1
digi_pitch:	.res 1
digi_vp:	.res 1
digi_remain:	.res 2
digi_active:	.res 1
digi_copyrate:	.res 1

;======================================================================
.segment "RODATA"
;======================================================================

SPC_BOOT = 0400h

;======================================================================
.segment "CODE"
;======================================================================

.i16
.a8
;**********************************************************************
;* upload driver
;**********************************************************************
spcBoot:			
:	ldx	REG_APUI00
	cpx	#0BBAAh
	bne	:-
	stx	REG_APUI01
	ldx	#SPC_BOOT
	stx	REG_APUI02
	lda	#0CCh
	sta	REG_APUI00
:	cmp	REG_APUI00
	bne	:-

	lda	f:SNESMOD_SPC
	xba
	lda	#0
	ldx	#1
	bra	sb_start

sb_send:
	xba
	lda	f:SNESMOD_SPC, x
	inx
	xba
:	cmp	REG_APUI00
	bne	:-
	ina

sb_start:
	rep	#20h
	sta	REG_APUI00
	sep	#20h
	cpx	#SNESMOD_SPC_END-SNESMOD_SPC
	bcc	sb_send

:	cmp	REG_APUI00
	bne	:-
	ina
	ina
	stz	REG_APUI01
	ldx	#SPC_BOOT
	stx	REG_APUI02
	sta	REG_APUI00
:	cmp	REG_APUI00
	bne	:-
	stz	REG_APUI00
	
	stz	spc_v
	stz	spc_q
	stz	spc_fwrite
	stz	spc_fread
	stz	spc_sfx_next
	
	stz	spc_pr+0
	stz	spc_pr+1
	stz	spc_pr+2
	stz	spc_pr+3
	rts

;**********************************************************************
spcSetBank:
	sta	spc_bank
	rts

.macro incptr
.scope
	iny
	iny
	
.ifndef HIROM
	bmi	_catch_overflow
	inc	spc_ptr+2
	ldy	#8000h
.else
	bne	_catch_overflow
	inc	spc_ptr+2
.endif

_catch_overflow:
.endscope
.endmacro
;**********************************************************************
; upload module to spc
; x = module_id
;**********************************************************************
spcLoad:
	phx
	jsr	spcFlush
	plx
	
	phx
	ldy	#SB_MODTABLE
	sty	spc2
	jsr	get_address
	rep	#20h
	lda	[spc_ptr], y
	tax
	
	incptr
	
	lda	[spc_ptr], y
	
	incptr
	
	sty	spc1
	asl
	adc	spc1
.ifndef HIROM
	bmi	:+
	ora	#8000h
.else
	bcc	:+
.endif
	inc	spc_ptr+2
:	tay
	
	sep	#20h
	lda	spc_v
	pha
:	cmp	REG_APUI01
	bne	:-
	lda	#CMD_LOAD
	sta	REG_APUI00
	pla
	eor	#80h
	ora	#01h
	sta	spc_v
	sta	REG_APUI01
:	cmp	REG_APUI01
	bne	:-
	jsr	do_transfer
	
	plx
	ldy	#SB_MODTABLE
	sty	spc2
	jsr	get_address
	incptr
	
	rep	#20h
	lda	[spc_ptr], y
	tax
	
	incptr
	
transfer_sources:
	lda	[spc_ptr], y
	sta	spc1
	
	incptr
	
	phy
	sep	#20h
	lda	spc_ptr+2
	pha
	phx
	
	jsr	transfer_source
	
	plx
	pla
	sta	spc_ptr+2
	ply
	
	dex
	bne	transfer_sources
@no_more_sources:
	stz	REG_APUI00
	lda	spc_v
	eor	#80h
	sta	spc_v
	sta	REG_APUI01
:	cmp	REG_APUI01
	bne	:-
	sta	spc_pr+1
	stz	spc_sfx_next
	
	rts
;**********************************************************************
; spc1 = source index
;**********************************************************************
transfer_source:	
	ldx	spc1
	ldy	#SB_SRCTABLE
	sty	spc2
	jsr	get_address
	
	lda	#01h
	sta	REG_APUI00
	rep	#20h
	lda	[spc_ptr], y
	incptr
	ina
	lsr
	tax
	lda	[spc_ptr], y
	sta	REG_APUI02
	incptr
	sep	#20h
	
	lda	spc_v
	eor	#80h
	ora	#01h
	sta	spc_v
	sta	REG_APUI01
:	cmp	REG_APUI01
	bne	:-
	cpx	#0
	beq	end_transfer
	bra	do_transfer

;**********************************************************************
transfer_again:
	eor	#80h
	sta	REG_APUI01
	sta	spc_v
	incptr
:	cmp	REG_APUI01
	bne	:-
do_transfer:
	rep	#20h
	lda	[spc_ptr], y
	sta	REG_APUI02
	sep	#20h
	lda	spc_v
	dex
	bne	transfer_again
	
	incptr

end_transfer:
	lda	#0
	sta	REG_APUI01
	sta	spc_v
:	cmp	REG_APUI01
	bne	:-
	sta	spc_pr+1
	rts

;--------------------------------------------------------------
get_address:
	lda	spc_bank
	sta	spc_ptr+2
	rep	#20h
	stx	spc1
	txa
	asl
	adc	spc1
	adc	spc2
	sta	spc_ptr
	
	lda	[spc_ptr]
	pha
	sep	#20h
	ldy	#2
	lda	[spc_ptr],y
	
	clc
	adc	spc_bank
	sta	spc_ptr+2
	ply
	stz	spc_ptr
	stz	spc_ptr+1
	rts

;**********************************************************************
;* x = id (index of the sample within the soundbank)
;**********************************************************************
spcLoadEffect:
	ldy	#SB_SRCTABLE
	sty	spc2
	jsr	get_address
	lda	spc_v
:	cmp	REG_APUI01
	bne	:-
	lda	#CMD_LOADE
	sta	REG_APUI00
	lda	spc_v
	eor	#80h
	ora	#01h
	sta	spc_v
	pha
	rep	#20h
	lda	[spc_ptr], y
	ina
	lsr
	incptr
	tax

	lda	[spc_ptr], y
	sta	REG_APUI02

	incptr
	sep	#20h

	pla
	sta	REG_APUI01
:	cmp	REG_APUI01
	bne	:-

	jsr	do_transfer
	lda	spc_sfx_next
	inc	spc_sfx_next
	rts
;**********************************************************************
; a = id, spc1 = params
;**********************************************************************
QueueMessage:
	php
	sei
	sep	#10h
	.i8
	pha				; Salva command ID na pilha
	ldx	spc_fwrite
	inx
	inx
	inx
	cpx	#48
	bne	:+
	ldx	#0
:	cpx	spc_fread		; Se fila estiver cheia, descarta com seguranca
	beq	@fifo_full

	ldx	spc_fwrite
	pla				; Recupera command ID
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
	pla				; Limpa pilha antes de sair
	plp
	.i16
	rts

;**********************************************************************
; flush fifo (com timeout seguro em 16-bit X)
;**********************************************************************
spcFlush:
	rep	#10h
	.i16
	ldx	#$0400			; Timeout de seguranca (1024 tentativas)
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

;**********************************************************************
; process spc messages (envia 1 mensagem atomica se SPC estiver livre)
;**********************************************************************
spcProcess:
spcProcessMessages:
	sep	#10h
	.i8
	lda	spc_fwrite
	cmp	spc_fread
	beq	@exit

	lda	spc_v			; Verifica se SPC700 ja aceitou a anterior
	cmp	REG_APUI01
	bne	@exit			; Se ocupado, tenta no proximo frame sem travar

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

;**********************************************************************
spcPlay:
	sta	spc1+1
	lda	#CMD_PLAY
	jmp	QueueMessage

spcStop:
	lda	#CMD_STOP
	jmp	QueueMessage

spcReadStatus:
	ldx	#5
	lda	REG_APUI02
@loop:
	cmp	REG_APUI02
	bne	spcReadStatus
	dex
	bne	@loop
	rts

spcReadPosition:
	ldx	#5
	lda	REG_APUI02
@loop:
	cmp	REG_APUI02
	bne	spcReadPosition
	dex
	bne	@loop
	rts

spcGetCues:
	lda	spc_q
	sta	spc1
	jsr	spcReadStatus
	and	#0Fh
	sta	spc_q
	sec
	sbc	spc1
	bcs	:+
	adc	#16
:	rts

spcGlobalVolume:
	sta	spc1
	lda	#CMD_VOL
	jmp	QueueMessage

spcSetModuleVolume:
	sta	spc1+1
	lda	#CMD_MVOL
	jmp	QueueMessage

spcFadeModuleVolume:
	sta	spc1+1
	tya
	sta	spc1
	lda	#CMD_FADE
	jmp	QueueMessage

spcEffect:
	asl	a
	asl	a
	asl	a
	asl	a
	sta	spc1
	txa
	ora	spc1
	sta	spc1
	tya
	sta	spc1+1
	lda	#CMD_FX
	jmp	QueueMessage

spcFxParams:
	sta	spc1+1
	txa
	sta	spc1
	lda	#CMD_FX2
	jmp	QueueMessage

spcClone:	
	sta	spc1
	lda	#CMD_CLONE
	jsr	QueueMessage
	jmp	spcProcess
