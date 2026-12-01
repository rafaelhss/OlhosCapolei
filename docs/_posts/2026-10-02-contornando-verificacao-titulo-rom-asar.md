---
layout: post
title: "Resolvendo o erro de validação de título no cabeçalho interno da ROM com Asar"
date: 2026-10-02
categories: snes 65816
---

Após compilar e executar o Asar nativo para aplicar o arquivo `main.asm` na ROM `jogo.smc`, o montador interrompeu a operação exibindo o erro `The ROM title appears to be "", which looks like garbage`, recusando-se a gravar o código compilado no arquivo final.

Por padrão, o Asar realiza uma verificação de integridade no cabeçalho interno (internal header) da ROM de Super Nintendo para evitar que patches sejam aplicados acidentalmente em arquivos corrompidos ou com mapeamento inválido. Quando a ROM alvo não possui um título ASCII válido registrado nesse cabeçalho — comum em ROMs de teste, modificadas ou sem header padrão — o assembler bloqueia a gravação por segurança.

```bash
# Aplicação do patch ignorando a validação do cabeçalho interno
./asar --no-title-check main.asm jogo.smc
```

A solução aplicada foi adicionar a flag `--no-title-check` diretamente na linha de comando ao invocar o Asar. Isso instrui o assembler a ignorar a leitura de validação do nome interno do cartucho e prosseguir normalmente com a injeção do código 65816 no arquivo `jogo.smc`.

Regra de ouro: ao trabalhar com ROMs de teste ou bases customizadas cujo cabeçalho interno não segue o padrão comercial da Nintendo, utilize `--no-title-check` para liberar a montagem no Asar.