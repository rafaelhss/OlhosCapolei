---
layout: post
title: "Blindagem de Ponteiros Longos de 24 Bits para Emuladores JavaScript"
date: 2026-11-08
categories: snes 65816
---

Durante os testes de multiplataforma, o jogo rodava perfeitamente no hardware real do SNES e no emulador Mesen, mas exibia blocos de lixo gráfico no lugar dos inimigos quando executado em emuladores baseados em JavaScript.

Ao utilizar a instrução de endereçamento indireto longo `lda [DP_TEMP_CALC], y`, o processador 65816 lê três bytes consecutivos na Direct Page para formar o endereço físico de 24 bits (Low Byte, High Byte e Bank Byte). Embora tivéssemos inicializado o terceiro byte de banco da estrutura principal, esquecemos de zerar o byte de banco do ponteiro temporário de cálculo (`z:DP_TEMP_CALC+2`). Enquanto o hardware real e emuladores ciclo-precisos mantinham o barramento residual limpo, o interpretador em JavaScript herdava lixo das operações matemáticas de física anteriores nesse endereço, desviando a leitura para regiões inválidas da memória.

```65816
        lda z:DP_ENEMY_STRUCT_PTR+1
        adc #0
        sta z:DP_TEMP_CALC+1
        
        ; Blindagem explícita para interpretadores JS
        lda #$00
        sta z:DP_TEMP_CALC+2    ; Trava o Bank Byte no Banco $00 da ROM
        
        lda [DP_TEMP_CALC], y
```

Resolvemos o problema forçando explicitamente `lda #$00` seguido de `sta z:DP_TEMP_CALC+2` imediatamente antes de executar a leitura com colchetes `[DP_TEMP_CALC], y`, garantindo que o endereço de 24 bits apontasse sempre para o banco `$00` da ROM.