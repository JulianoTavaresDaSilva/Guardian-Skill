# Guardian

Guardian é uma skill preliminar para coordenar mudanças em repositórios com Codex e Orca, da confirmação do escopo à decisão de integração por PR. O responsável autoriza o trabalho, o worker executa o despacho e o Guardian revisa com evidência do HEAD final. No alpha, use worker implementador e Guardian revisor. O Worker Reviewer nativo somente leitura depende de comprovação técnica para a versão estável.

## Uso progressivo

Descubra e invoque `$guardian` em uma sessão Codex do projeto. O catálogo expõe nome e descrição. Ao ativar a skill, leia o núcleo e consulte as referências exigidas pela ação.

| Camada | Quando consultar |
| --- | --- |
| [Núcleo universal](guardian/SKILL.md) | Em todo uso, para aplicar os invariantes e os papéis. |
| [Padrões globais](guardian/references/defaults.md) | Ao escolher delegação, modelo, esforço e skills e ao planejar leituras e validações. |
| [Integração Orca e Codex](guardian/references/orca-codex.md) | Ao operar Runs, conferir recibos ou recuperar uma sessão. |
| Configuração do projeto | Leia o `AGENTS.md` local ou a referência indicada por ele. Valide o [onboarding](guardian/references/onboarding.md) ao iniciar em um projeto ou sessão nova e quando a configuração mudar. |

Confirme checkout, remoto, base, destino, escopo, autoridade e comandos locais de validação no onboarding. A política aplicável e a autorização daquele projeto delimitam a execução. Em seguida, consulte [workers](guardian/references/workers.md) para despachar ou revisar trabalho e [entrega](guardian/references/delivery.md) para decidir o modo de integração e conduzir o PR.

## Descoberta antes de instalar

Faça este inventário somente por leitura no **Codex desktop oficial** e no **Codex do perfil gerenciado do Orca**, separadamente. Limite a inspeção a metadados do ambiente e arquivos locais autorizados da skill. Preserve configurações e cópias instaladas.

1. **Confirme o ambiente efetivo.** Registre versão do app e do Codex, host, conta/perfil ativo e diretório de trabalho da sessão. No Windows, confirme se o agente roda nativamente ou em WSL2, com a distribuição e o usuário efetivos. O terminal integrado tem configuração própria. No Orca, use a conta selecionada para Guardian ou worker e confirme o host e o workspace efetivos pelos metadados permitidos e, quando houver despacho, pelo recibo. No shell da própria sessão, confira o diretório atual, `git rev-parse --show-toplevel`, `git rev-parse HEAD` e a origem local do checkout. [ChatGPT desktop para Windows](https://learn.chatgpt.com/docs/windows/windows-app#windows-subsystem-for-linux-wsl)
2. **Inventarie as raízes candidatas.** No Codex atual, confira `.agents/skills` do diretório de trabalho até a raiz real do Git (`REPO`), `.agents/skills` no diretório pessoal efetivo (`USER`), a origem compartilhada do administrador (`ADMIN`, `/etc/codex/skills` no ambiente Unix aplicável) e as skills distribuídas com o Codex (`SYSTEM`). No perfil gerenciado, confirme os caminhos que o próprio perfil expõe, inclusive as origens gerenciadas e `.system` quando presentes. Caminhos e catálogos de outra conta, host ou superfície requerem confirmação própria. Para cada candidata `guardian`, registre caminho absoluto e alvo resolvido, `name`, `metadata.version` e SHA-256 dos bytes do `SKILL.md`. Use `Get-FileHash -LiteralPath <arquivo> -Algorithm SHA256` ou `sha256sum -- <arquivo>` no host correspondente. [Locais de descoberta do Codex](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills)
3. **Confronte com uma sessão nova por superfície.** Confira o catálogo de skills, o nome, a descrição e a origem quando exposta. Se houver cópia aprovada disponível, confirme o `SKILL.md` efetivamente lido em uma invocação de diagnóstico sem ações de fluxo. Compare caminho, versão e hash com o inventário. Nomes iguais podem aparecer no seletor e o nome por si só é insuficiente para estabelecer precedência. Registre também ausência e campos que a superfície omite.
4. **Confirme as capacidades separadamente.** Registre suporte ao formato `SKILL.md`, descoberta/carregamento da Guardian e disponibilidade da orquestração na sessão. No Orca, siga a instrução de descoberta instalada e leia `skills get orchestration` pelo executável efetivo para obter o guia compatível com aquela versão. Confira a ajuda dos comandos aplicáveis sem lançar workers ou alterar estado no inventário. Registre o que o guia documenta e o que a sessão confirma. [Integração Orca e Codex](guardian/references/orca-codex.md)

Raiz incorreta, origem ou identidade ambígua, ou evidência insuficiente para escolher o destino suspendem o piloto. Informe o responsável pelo projeto e a autoridade da conta/perfil com as raízes candidatas e a divergência observada. Preserve as cópias e configurações para diagnóstico.

## Instalação versionada sob autorização

1. Obtenha autorização para instalar ou alterar a Guardian no ambiente de destino. Confirme a conta, o host e o diretório efetivo de descoberta do Codex que executará Guardian e workers. Se os destinos forem diferentes, confirme cada um. Use o caminho absoluto de um diretório existente em volume local, abaixo da raiz do volume e acessível sem links simbólicos, junções ou outros pontos de reanálise.
2. Obtenha o instalador revisado e o ZIP da versão exata pelo canal autorizado do repositório privado `JulianoTavaresDaSilva/Guardian-Skill`. Registre a origem, a versão, o SHA completo do commit do pacote e o SHA completo do commit de origem do instalador. Para um instalador recebido como arquivo, registre e confira também o SHA-256 do próprio `.ps1` contra a referência confiável aplicável. Obtenha o SHA-256 esperado do ZIP por um canal confiável separado, vinculado à versão e ao artefato pela fonte responsável, e compare-o com o hash do ZIP recebido. Guarde os valores com seus rótulos para atualização ou rollback. O SHA-256 do ZIP identifica o pacote, enquanto o SHA-256 do `SKILL.md` identifica o arquivo lido pela sessão e deve corresponder à entrada do manifesto.
3. Em Windows PowerShell 5.1, consulte a ajuda do [instalador](scripts/install-guardian.ps1). Os exemplos de rollback e recuperação abaixo seguem o contrato revisado em `08c974e6ce794abc30f6fbee4dffdc7fc66a8a41`. Reserve as alterações da skill para um intervalo em que os Runs que dependem dela possam terminar ou seguir com a versão registrada, sem trocar os arquivos em uso por esses Runs.

```powershell
$installer = (Resolve-Path -LiteralPath '.\scripts\install-guardian.ps1').Path
Get-Help $installer -Full
Get-Help $installer -Examples
```

Nos comandos abaixo, preencha `$discoveryRoot` com o destino absoluto confirmado. Use o caminho do ZIP em `$packagePath`, a versão exata em `$version` e o SHA-256 recebido em `$trustedSha256`. Para atualizar, use as variáveis `$nextPackagePath`, `$nextVersion` e `$trustedNextSha256` da nova versão.

```powershell
if ((Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash -ine $trustedSha256) {
    throw 'ZIP SHA-256 mismatch.'
}
& $installer -Action Install -DiscoveryRoot $discoveryRoot -Version $version `
    -Sha256 $trustedSha256 -PackagePath $packagePath
```

A instalação requer que o caminho `guardian` esteja livre. A atualização exige uma instalação gerenciada e verificada e um pacote compatível de maior precedência SemVer, inclusive de outra série. Alterar apenas os metadados de build mantém a mesma precedência.

```powershell
if ((Get-FileHash -LiteralPath $nextPackagePath -Algorithm SHA256).Hash -ine $trustedNextSha256) {
    throw 'ZIP SHA-256 mismatch.'
}
& $installer -Action Update -DiscoveryRoot $discoveryRoot -Version $nextVersion `
    -Sha256 $trustedNextSha256 -PackagePath $nextPackagePath
```

### Rollback e desativação

Para rollback, informe a versão imediatamente anterior do recibo e seu SHA-256 de fonte confiável. Se o ZIP anterior estiver ausente do cache, indique o caminho do ZIP confiável em `$trustedPreviousZip` para repor a entrada. Se o cache já estiver disponível, omita `-PackagePath`. Uma entrada existente precisa passar pela verificação. A versão deslocada pelo rollback passa a ser a anterior.

```powershell
& $installer -Action Rollback -DiscoveryRoot $discoveryRoot -Version $previousVersion `
    -Sha256 $trustedPreviousSha256 -PackagePath $trustedPreviousZip
```

Para `Deactivate`, consulte o `Get-Help` do instalador. A desativação exige uma instalação gerenciada íntegra e verificada, inclusive quando o recibo contém histórico. Use a versão ativa e seu SHA-256 confiável. O instalador preserva a skill e o recibo completo em `recovery-*`, fora da descoberta. Após desativar, uma reinstalação exige ZIP confiável e a verificação de uma instalação nova.

O instalador gerencia `<DiscoveryRoot>\guardian` e reserva o diretório irmão `<DiscoveryRoot>.guardian-installer` para o lock, o recibo `installed.txt`, os ZIPs nomeados por SHA-256 e as pastas `transaction-*`. Preserve esse estado para rollback e diagnóstico. Mantenha perfis, outras skills, projetos e registros de Runs no contexto que já os administra. Use os mecanismos do Run para preservar IDs, custódia e evidência ao trocar de sessão.

### Recuperar uma ativação interrompida

1. Suspenda o uso da Guardian diante de interrupção ou inconsistência. Uma troca da alpha.2 pode ter deixado uma árvore visível sem recibo correspondente. Registre comando, versão, mensagem, caminhos e possível operação em andamento. Preserve o lock, a árvore, os recibos, o cache, o staging e as pastas de recuperação.
2. Com a operação anterior encerrada, identifique no diagnóstico o nome exato da pasta de transação, no formato `transaction-<32 hex>` com dígitos hexadecimais minúsculos. Leia a primeira linha de `installed.txt` no staging para identificar a versão pretendida. Se o recibo já tiver sido publicado, leia `installed.txt` na raiz do diretório de estado. Confirme a versão pretendida e obtenha o SHA-256 esperado do ZIP em um registro confiável da versão, independente do recibo.
3. Inspecione a fase com o instalador revisado antes de recuperar. Se a inspeção confirmar o estado e a recuperação estiver autorizada, repita o mesmo comando sem `-Inspect` para concluir a ativação da versão pretendida.

   ```powershell
   & $installer -Action Recover -DiscoveryRoot $discoveryRoot -TransactionId $transactionId `
       -Version $intendedVersion -Sha256 $trustedIntendedSha256 -Inspect
   ```

4. Confira a árvore inteira e seus hashes, o recibo ativo e seu histórico. Verifique a descoberta em sessões novas de Guardian e worker antes de retomar o uso.

Em caso de `Deactivate` interrompido ou evidência ausente, ambígua ou divergente, preserve o estado para revisão autorizada. Na desativação interrompida, confira o destino, a pasta `recovery-*` e o recibo possivelmente ainda na raiz do estado. Mantenha os recibos intactos e deixe estados desconhecidos fora de adoção. Preserve os diagnósticos no ambiente autorizado e omita caminhos privados e dados sensíveis ao compartilhá-los.

### Confirmar descoberta e versão

Após cada instalação, atualização ou rollback, abra novas sessões no ambiente efetivo de Guardian e dos workers que usarão a skill. Confira nome e origem no catálogo, invoque `$guardian` para diagnóstico e identifique qual `SKILL.md` a sessão leu. Compare caminho resolvido, `metadata.version` com o recibo e SHA-256 do arquivo com o manifesto. Confira o acesso às referências e revalide o onboarding por projeto. Para rollback, repita a comparação com a versão restaurada, incluindo recibo, histórico e arquivos. Registre por sessão a capacidade de descoberta e as evidências de acesso à orquestração que o ambiente oferece.

Após desativar, confira a ausência da cópia no caminho gerenciado e a integridade da árvore, do recibo e do histórico preservados fora da descoberta. Abra novas sessões nesses mesmos ambientes e confirme a ausência da origem gerenciada no catálogo. Se o nome ainda aparecer, identifique a outra origem antes de concluir. [Matriz de aceite](tests/scenarios.md)

## ZIP local de teste

Execute a partir da raiz do clone autorizado, em Windows PowerShell 5.1 com Git no `PATH`. Para empacotar `0.1.0-alpha.3`, use o HEAD do commit revisado que já contém essa versão em `guardian/SKILL.md`. O exemplo resolve esse SHA e verifica a versão antes de criar o ZIP. `git archive` lê o commit e preserva os bytes dos arquivos, inclusive as quebras de linha. O ZIP contém apenas `guardian/` e `manifest.txt` na raiz. Mantenha README, changelog, instalador, diagnósticos, anexos, textos de skills externas, credenciais, registros e permissões de projetos fora do pacote.

O formato usa arquivos de texto em UTF-8 sem BOM. A primeira linha do manifesto é `version <SemVer>`. Cada linha seguinte contém o SHA-256 do arquivo, dois espaços e o caminho `guardian/...` com barras normais. Os componentes começam com letra ASCII, dígito ou sublinhado e admitem também ponto e hífen nas demais posições, respeitando nomes válidos no Windows. As entradas de diretório opcionais correspondem aos pais dos arquivos listados. O frontmatter de `guardian/SKILL.md` contém `name: guardian`, uma descrição escalar de uma linha e `metadata` com `version` indentado por dois espaços, igual à versão solicitada e à do manifesto.

```powershell
$ErrorActionPreference = 'Stop'
$commit = git rev-parse --verify 'HEAD^{commit}'
if ($LASTEXITCODE -ne 0) { throw 'Could not resolve the reviewed HEAD.' }
$version = '0.1.0-alpha.3'
$skill = git show "${commit}:guardian/SKILL.md"
$versionLines = "  version: $version", ('  version: "{0}"' -f $version), ("  version: '{0}'" -f $version)
if ($LASTEXITCODE -ne 0 -or -not ($skill | Where-Object { $_ -cin $versionLines })) {
    throw 'The reviewed commit must contain the requested Guardian version.'
}
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('guardian-test-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $scratch
$packagePath = Join-Path $scratch 'guardian.zip'

git -c core.autocrlf=false -c core.eol=lf archive --format=zip --output=$packagePath $commit -- guardian/
if ($LASTEXITCODE -ne 0) { throw 'Could not archive the pinned commit.' }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($packagePath)
try {
    $records = foreach ($entry in $zip.Entries) {
        if ($entry.FullName.EndsWith('/')) { continue }
        $stream = $entry.Open()
        try {
            $hash = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash.ToLowerInvariant()
            "$hash  $($entry.FullName)"
        } finally {
            $stream.Dispose()
        }
    }
} finally {
    $zip.Dispose()
}

$manifest = (@("version $version") + @($records)) -join "`n"
$zip = [IO.Compression.ZipFile]::Open($packagePath, 'Update')
try {
    $entry = $zip.CreateEntry('manifest.txt')
    $entry.LastWriteTime = $zip.GetEntry('guardian/SKILL.md').LastWriteTime
    $writer = [IO.StreamWriter]::new($entry.Open(), [Text.UTF8Encoding]::new($false))
    try {
        $writer.Write($manifest + "`n")
    } finally {
        $writer.Dispose()
    }
} finally {
    $zip.Dispose()
}

$localTestSha256 = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash
"$localTestSha256  $packagePath"
```

Anote `$localTestSha256` no momento da geração confiável. O valor serve para verificar este ZIP de teste. Para ensaiar a validação de estrutura, manifesto e hashes, use o instalador revisado apenas em um diretório recém-criado na área descartável. Compare o ZIP com o digest anotado na geração. Esse procedimento não publica uma versão.

Na execução candidata da alpha.3, o Guardian registra o SHA-256 do ZIP final junto da versão, da origem e dos commits exatos usados para o pacote e o instalador.

```powershell
$testRoot = Join-Path $scratch 'skills'
$null = New-Item -ItemType Directory -Path $testRoot
if ((Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash -ine $localTestSha256) {
    throw 'Local test ZIP SHA-256 mismatch.'
}
& $installer -Action Install -DiscoveryRoot $testRoot -Version $version `
    -Sha256 $localTestSha256 -PackagePath $packagePath
Get-Content -LiteralPath "$testRoot.guardian-installer\installed.txt"
```

## Validação e adoção

Consulte os [cenários de aceite](tests/scenarios.md) e o [validador local](tests/validate-repository.ps1). Acompanhe evidências e gates no [changelog](CHANGELOG.md).

Execute o teste automatizado do instalador a partir da raiz do repositório com Windows PowerShell 5.1.

```powershell
powershell.exe -NoProfile -NonInteractive -File .\tests\test-install-guardian.ps1
```

Para adotar a Guardian, autorize um piloto e use um PR separado em cada projeto consumidor. Registre a versão e o digest no piloto, confirme descoberta e política local nas sessões de Guardian e workers e execute as validações obrigatórias do projeto. Mantenha disponível a versão anterior gerenciada, quando houver, com seu digest confiável para rollback. Na primeira instalação, combine com o administrador do piloto como desativar e, se necessário, reinstalar a skill. Após a recuperação, repita a confirmação em novas sessões e rode as validações do projeto antes de retomar. A NextMotive fica fora deste piloto.
