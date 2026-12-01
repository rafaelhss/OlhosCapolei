---
layout: post
title: "Simulação de Transparência e Efeito Listado via Flickering de Sprites na OAM"
date: 2026-11-06
categories: snes 65816
---

Em jogos *beat 'em up* de Super Nintendo como *Final Fight 3*, ao atingir um inimigo, o sprite recebe um efeito visual rajado ou semi-transparente sem o uso de gráficos duplicados na ROM nem do hardware de *alpha-blending* da PPU, o que evitaria consumo extra de memória e lentidão (*slowdown*) na tela.

A técnica explora o funcionamento da taxa de atualização de 60 Hz (60 quadros por segundo) em conjunto com a persistência retiniana do olho humano e a persistência do fósforo das antigas TVs CRT. Como cada quadro dura 16,6 milissegundos, ligar e desligar a renderização de um objeto a cada frame alterna a imagem 30 vezes por segundo, fundindo o sprite desenhado com o quadro vazio e gerando a ilusão de listras ou transparência mesmo em monitores modernos.

```65816
; Exemplo de alternância de visibilidade por frame na rotina de OAM
LDA \$Frame_Counter      ; Carrega contador de frames
AND #\$0001              ; Verifica se o frame atual é par ou ímpar
BEQ .mostrar_sprite     ; Se for par, mantém posição Y original

LDA #\$00F0              ; Define coordenada Y = 240 (fora das 224 linhas visíveis)
STA \$OAM_Buffer_Y,X     ; Move o sprite para a área de overscan
.mostrar_sprite:
```

Na prática, a implementação usa uma flag na memória RAM verificada a cada ciclo de *V-Blank*. Nos quadros ímpares, o código esconde o objeto sem removê-lo da lógica do jogo por meio de dois métodos na memória OAM (*Object Attribute Memory*): movendo sua coordenada vertical (Y) para a zona invisível de *overscan* (valores como 224 ou 240, além das 224 linhas visíveis da resolução) ou alterando os bits de prioridade do sprite para um nível inferior ao das camadas de fundo (BG0 a BG3), ocultando-o atrás do cenário.

Regra de ouro: alternar a posição Y para fora da área visível ou rebaixar a prioridade na OAM frame a frame simula transparência a custo zero de processamento para a PPU e economiza espaço precioso na ROM.