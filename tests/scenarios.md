# Validação inicial do repositório

## Execução local

Em Windows PowerShell 5.1, execute a partir da raiz do repositório com o Git
no `PATH`, o commit a validar em `HEAD` e os objetos da base do PR disponíveis
localmente. Para este lote, a base é `cd3f2b0e672185b7cce4f2011d6e06828b4cfafd`.
Em outro PR, informe o SHA de `main` usado como base desse PR.

```powershell
powershell.exe -NoProfile -File .\tests\validate-repository.ps1 -BaseCommit cd3f2b0e672185b7cce4f2011d6e06828b4cfafd
```

O diff de três pontos inspeciona as alterações introduzidas pelo PR desde o
ancestral comum. No GitHub, o workflow fornece os dois SHAs do evento e o
checkout com histórico completo disponibiliza os objetos Git. A codificação e
a sintaxe são verificadas na árvore de trabalho, que no CI é o resultado da
mesclagem temporária do PR com a base. Use uma árvore limpa para reproduzir o
resultado localmente e reproduza essa mesclagem para verificar o mesmo conteúdo
quando `main` tiver avançado.

## Resultados esperados

| Caso | Resultado |
| --- | --- |
| Diff sem erros de whitespace, arquivos textuais rastreados em UTF-8 sem BOM e sintaxe PowerShell válida | Sucesso |
| Repositório sem arquivos PowerShell ou arquivo válido com espaços no nome | Sucesso |
| Whitespace inválido no diff, como espaço no fim de uma linha adicionada | Falha |
| BOM UTF-8 ou sequência de bytes UTF-8 inválida em arquivo textual rastreado | Falha com o caminho do arquivo |
| Sintaxe inválida em `.ps1`, `.psm1` ou `.psd1` | Falha com caminho, linha e coluna |

O validador usa uma lista de extensões e nomes textuais. Formatos binários como
`.png`, `.zip` e `.dll` ficam fora dessa verificação. O parser do PowerShell
lê o texto sem executar os arquivos inspecionados. Reproduza os casos de falha
em uma cópia temporária e adicione os arquivos de teste ao índice do Git para
incluí-los na verificação. Para testar whitespace, faça um commit na cópia.

## Aceite no PR

- O Guardian revisa o diff no HEAD final e exige uma execução bem-sucedida do
  job `Validate repository` para aquele PR antes de aceitar este lote.
- O GitHub executa o workflow para PRs destinados a `main` com Actions habilitado
  e uma referência de mesclagem disponível. O GitHub só bloqueia a mesclagem por
  esse status se uma regra do repositório o exigir. Este lote configura o workflow.

O escopo deste lote é whitespace, codificação e sintaxe. Descoberta da skill,
resolução de referências, empacotamento, instalação e cenários de fluxo ficam
para os próximos lotes.
