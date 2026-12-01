---
layout: post
title: "Leitura eficiente do Joypad usando Auto-polling de hardware sem poluir a pilha"
date: 2026-10-22
categories: snes 65816
---

Ao ativar o bit de Auto-polling (`#$81`) no registrador `NMITIMEN`, o controle parou de responder tanto no console real quanto no emulador Mesen, pois a rotina antiga tentava fazer leitura manual na porta do controle ao mesmo tempo.

Quando o Auto-polling está ativo no SNES, o próprio hardware faz a varredura elétrica durante o V-Blank e deposita o resultado de 16 bits nos registradores `$4218` e `$4219` (`JOY1L`), conflitando com leituras manuais. Além disso, passar ponteiros de variáveis pela pilha (`phd`/`tcd`) a cada frame gerava desperdício desnecessário de ciclos de CPU.

```65816
.proc ReadJoypad1
WaitForJoypad:
        lda HVBJOY              ; Lê status do barramento da PPU
        and #$01                ; Testa se o Auto-polling ainda está lendo
        bne WaitForJoypad
        rep #$20                ; Abre A em 16-bit
        lda JOYRAW1             ; Guarda estado do frame anterior
        tay
        lda JOY1L               ; Lê botões atuais direto do hardware
        sta JOYRAW1
        sta JOYHELD1            ; Botões segurados = leitura atual
        tya
        eor #$FFFF              ; Inverte frame anterior (NOT)
        and JOYRAW1             ; Isola botões recém-clicados (Trigger)
        sta JOYTRIGGER1
        sep #$20                ; Retorna A para 8-bit
        rts
.endproc
```

Reescrevemos a `ReadJoypad1` no `Joypad.s` para aguardar a conclusão do hardware via `HVBJOY`, ler `JOY1L` em 16-bit diretamente para as variáveis globais da WRAM (`JOYRAW1` e `JOYHELD1`) e calcular o `JOYTRIGGER1` usando lógica booleana (`Trigger = Raw AND (NOT Held_Anterior)`), removendo toda a manipulação de pilha do `GameLoop`.

Aproveite o Auto-polling nativo do SNES (`NMITIMEN = #$81`) e calcule transições de cliques únicos com `EOR #$FFFF` e `AND` em 16-bit para obter resposta imediata sem overhead de pilha.