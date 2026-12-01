---
layout: post
title: "Preservacao da Pagina da VRAM ao Manipular Prioridade de Sprites na OAM"
date: 2026-11-04
categories: snes 65816
---

Ao tentar alterar dinamicamente a profundidade das armas na `OAMMIRROR` para que ficassem atrás dos personagens no chão e na frente quando equipadas, as armas passaram a exibir tiles corrompidos puxados da página errada da VRAM.

No byte de atributos da OAM do SNES, os bits 4 e 5 controlam a prioridade (profundidade), enquanto o **Bit 0** seleciona a página da VRAM (0 ou 1). Máscaras mal aplicadas ou operações com `eor` acabavam invertendo ou zerando o Bit 0 e as paletas, fazendo o sprite buscar gráficos na página errada da VRAM.

```65816
; Mascara $CF (%11001111) limpa apenas os bits 4 e 5 de prioridade
lda z:DP_TEMP_00
and #$CF            ; Preserva Bit 0 (VRAM Page), Paletas (Bits 1-3) e Flips (Bits 6-7)
```

Identificamos que para manipular os bits de prioridade (bits 4 e 5) sem corromper a página da VRAM (bit 0) ou os bits de espelhamento (`\(40` para H-Flip), qualquer máscara de limpeza deve preservar os demais bits usando `and #\)CF` (`%11001111`) em modo estrito de 8 bits (`.a8`), evitando também desequilibrar o ponteiro `X` da `OAMMIRROR` na pilha.