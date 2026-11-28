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

## Instalação versionada sob autorização

1. Obtenha autorização para instalar ou alterar a Guardian no ambiente de destino. Confirme a conta, o host e o diretório efetivo de descoberta do Codex que executará Guardian e workers. Se os destinos forem diferentes, confirme cada um. Use o caminho absoluto de um diretório existente em volume local, abaixo da raiz do volume e acessível sem links simbólicos, junções ou outros pontos de reanálise.
2. Obtenha o instalador revisado, o ZIP da versão exata e a identificação do artefato pelo canal autorizado do repositório privado `JulianoTavaresDaSilva/Guardian-Skill`. Obtenha o SHA-256 esperado por um canal confiável separado, vinculado à versão e ao artefato pela fonte responsável. Calcular o hash do ZIP recebido permite compará-lo com esse valor. Guarde versão, digest e procedência para atualização ou rollback.
3. Em Windows PowerShell 5.1, consulte a ajuda do [instalador](scripts/install-guardian.ps1). Use os exemplos correspondentes à operação autorizada. Reserve as alterações da skill para um intervalo em que os Runs que dependem dela possam terminar ou seguir com a versão registrada, sem trocar os arquivos em uso por esses Runs.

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

Para rollback, informe a versão exata e o checksum confiável da versão imediatamente anterior em `$previousVersion` e `$trustedPreviousSha256`. O instalador usa o ZIP local em cache. A versão deslocada pelo rollback passa a ser a anterior.

```powershell
& $installer -Action Rollback -DiscoveryRoot $discoveryRoot -Version $previousVersion `
    -Sha256 $trustedPreviousSha256
```

Para desativar, use a versão instalada e seu SHA-256 confiável. A operação requer uma instalação gerenciada intacta com um único registro de versão no recibo, sem versão anterior para rollback. O instalador verifica o ZIP em cache, o recibo e a árvore instalada. Em seguida, move a skill e o recibo para recuperação no diretório de estado irmão já existente, fora da descoberta. Após desativar, é possível reinstalar pelo procedimento de instalação com um ZIP confiável.

```powershell
& $installer -Action Deactivate -DiscoveryRoot $discoveryRoot -Version $version `
    -Sha256 $trustedSha256
```

O instalador gerencia `<DiscoveryRoot>\guardian` e reserva o diretório irmão `<DiscoveryRoot>.guardian-installer` para o lock, o recibo `installed.txt`, os ZIPs nomeados por SHA-256 e as pastas `transaction-*`. Preserve esse estado para rollback e diagnóstico. Mantenha perfis, outras skills, projetos e registros de Runs no contexto que já os administra. Use os mecanismos do Run para preservar IDs, custódia e evidência ao trocar de sessão.

Se houver falha ou interrupção, registre a mensagem e preserve a árvore ativa, o recibo, os ZIPs e a pasta de transação indicada. Inspecione o lock e confirme se há outra operação em andamento. Confira se o recibo, o cache e os arquivos ativos correspondem. Colisão com cópia não gerenciada, arquivos modificados, entradas estranhas no estado reservado ou divergência entre recibo e árvore exigem revisão do operador antes de nova tentativa. Uma mensagem de commit concluído com aviso de limpeza indica que a troca foi concluída. Inspecione o staging remanescente antes de intervir.

Após uma interrupção abrupta na desativação, confira o destino e a área de recuperação antes de retomar. Preserve os diagnósticos no ambiente autorizado e omita caminhos privados e dados sensíveis ao compartilhar evidências.

### Confirmar descoberta e versão

Após cada instalação, atualização ou rollback, abra novas sessões no ambiente efetivo de Guardian e dos workers que usarão a skill. Confira o nome e a origem no catálogo, invoque `$guardian` e verifique qual `SKILL.md` a sessão leu. Confirme que o caminho se resolve à cópia esperada, que `metadata.version` coincide com o recibo e que as referências relevantes estão acessíveis. Se houver outra cópia com o mesmo nome, confirme a origem selecionada antes de depender da skill. Registre versão, origem, digest e evidência por ambiente e valide o onboarding em cada projeto.

Após desativar, abra novas sessões nesses mesmos ambientes e confirme que a cópia gerenciada saiu do catálogo. Se o nome ainda aparecer, confira de qual caminho vem a outra cópia.

## ZIP local de teste

Execute a partir da raiz do clone autorizado, em Windows PowerShell 5.1 com Git no `PATH`. Para empacotar `0.1.0-alpha.2`, confirme que o HEAD corresponde ao commit revisado da versão e fixe em `$commit` o SHA completo desse commit. O exemplo captura o SHA do HEAD já verificado. `git archive` lê o commit e preserva os bytes dos arquivos, inclusive as quebras de linha. O ZIP contém apenas `guardian/` e `manifest.txt` na raiz. Mantenha README, changelog, instalador, diagnósticos, anexos, textos de skills externas, credenciais, registros e permissões de projetos fora do pacote.

O formato usa arquivos de texto em UTF-8 sem BOM. A primeira linha do manifesto é `version <SemVer>`. Cada linha seguinte contém o SHA-256 do arquivo, dois espaços e o caminho `guardian/...` com barras normais. Os componentes começam com letra ASCII, dígito ou sublinhado e admitem também ponto e hífen nas demais posições, respeitando nomes válidos no Windows. As entradas de diretório opcionais correspondem aos pais dos arquivos listados. O frontmatter de `guardian/SKILL.md` contém `name: guardian`, uma descrição escalar de uma linha e `metadata` com `version` indentado por dois espaços, igual à versão solicitada e à do manifesto.

```powershell
$ErrorActionPreference = 'Stop'
$commit = git rev-parse --verify 'HEAD^{commit}'
if ($LASTEXITCODE -ne 0) { throw 'Could not resolve the reviewed HEAD.' }
$version = '0.1.0-alpha.2'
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
