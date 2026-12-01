---
layout: post
title: "Expansão de Arquivos Binários de Tiles para Edição no YY-CHR"
date: 2026-10-16
categories: snes 65816
---

Ao desenhar novos sprites na segunda linha da grade do YY-CHR e salvar o arquivo `.vra`, os desenhos desapareciam ao reabrir o arquivo, fazendo com que os índices de tiles referenciados no `Init.s` (`#$14` em diante) apontassem para dados inexistentes.

O YY-CHR adapta a área editável e salvável estritamente ao tamanho físico em bytes do arquivo aberto e não possui opção nativa de menu para expandir arquivos. Como o arquivo original tinha 512 bytes (`$0200`), ele comportava exatamente 16 tiles de 8x8 pixels em 4BPP (16 x 32 bytes = 512 bytes), descartando qualquer desenho feito além do tile `$0F`.

```bash
fsutil file createnew Sprites6.vra 2048
```

A solução definitiva foi criar um novo arquivo binário vazio com o tamanho expandido de 2048 bytes (`\$0800`) pelo terminal usando `fsutil`, copiar os tiles da primeira linha do arquivo antigo para o novo no YY-CHR e salvar os novos desenhos nas linhas seguintes sem perda de dados.