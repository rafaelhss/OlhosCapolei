---
layout: post
title: "Animação de Sprites em 8-bit e Sintaxe de Indexação no ca65"
date: 2026-10-21
categories: snes 65816
---

Precisávamos implementar o segundo quadro de animação (`InimigoGrande_Layout_Frame1`) para o inimigo de 12 blocos na tela, alternando os tiles do corpo enquanto a cabeça permanecia estática. Ao tentar ler o ID do tile somando offsets diretamente na instrução (`lda Tabela + 2, Y`), o montador ca65 rejeitou o código com erros de modo de endereçamento ilegal (`Illegal addressing mode`) e caracteres inválidos.

Na arquitetura 65816 e na sintaxe estrita do montador ca65, não é possível combinar um deslocamento constante diretamente com um registrador de índice na mesma instrução absoluta indexada. Além disso, o uso de acentos ou caracteres especiais nos comentários gerava falhas de mapeamento no compilador, e o segmento `ZEROPAGE` causava erro no vinculador `ld65` por não estar mapeado no arquivo de configuração de memória do projeto.

```65816
        lda InimigoGrande + EnemyStruct::Anim_Frame
        beq Frame0
Frame1:
        lda InimigoGrande_Layout_Frame1, Y  ; Le o Tile ID do Layout 1
        bra WriteTile
Frame0:
        lda InimigoGrande_Layout, Y         ; Le o Tile ID do Layout 0
WriteTile:
        sta OAMMIRROR, X
        inx
        iny                                 ; Avanca Y passo a passo
```

Removemos a necessidade de `ZEROPAGE` e criamos a segunda tabela de 48 bytes usando os próximos tiles livres da VRAM (`$0C` a `$0F` e `$1C` a `$1F`). Na rotina `DrawEnemy1`, reestruturamos o laço para avançar o registrador `Y` (travado em 16-bit via `.i16`) byte a byte com a instrução `iny` a cada atributo copiado para a `OAMMIRROR`, chaveando a tabela de leitura com base no valor de `Anim_Frame`.

Manter os registradores de índice `X` e `Y` sempre fixos em 16-bit (`.i16`) evita o uso redundante de `rep #$10` e permite navegar pelas tabelas de layout e pela OAM sem alterar o modo de 8-bit do acumulador.