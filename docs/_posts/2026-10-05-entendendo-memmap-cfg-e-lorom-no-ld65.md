---
layout: post
title: "Por que precisamos do memmap.cfg e como funciona o mapeamento LoROM"
date: 2026-10-05
categories: snes 65816
---

Ao iniciar o setup de desenvolvimento no cc65/ld65, surgiu a dúvida sobre a real necessidade do arquivo `memmap.cfg` e a diferença prática entre os modos LoROM e HiROM para organizar um primeiro projeto.

O código Assembly puro não sabe onde deve ser gravado fisicamente no cartucho. No modo LoROM, o SNES mapeia a ROM em blocos de 32 KB (iniciando em `$008000`), reservando a outra metade de cada banco para acesso direto aos registradores de hardware (PPU, WRAM, controles). Além disso, o console exige que os vetores de interrupção (como o `Reset`) estejam gravados exatamente no endereço fixo `$00FFE4` para conseguir inicializar.

```ld65
MEMORY {
    ROM0: start = $008000, size = $8000, fill = yes;
}
SEGMENTS {
    CODE:   load = ROM0, align = $100;
    VECTOR: load = ROM0, start = $00ffe4;
}
```

Configuramos o linker `ld65` com o `memmap.cfg` estruturado em LoROM de 32 KB, garantindo o preenchimento completo do arquivo (`fill = yes`) e cravando o segmento `VECTOR` no endereço exigido pelo hardware.

Regra de ouro: para projetos iniciais, o LoROM é a escolha ideal por permitir acessar os registradores de hardware e os dados da ROM no mesmo banco sem precisar gerenciar trocas complexas de bancos de memória.