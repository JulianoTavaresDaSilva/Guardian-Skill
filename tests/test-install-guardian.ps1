#requires -Version 5.1

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression
$installer = Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\install-guardian.ps1'
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$wrongHash = '0' * 64

function Assert-Equal($Expected, $Actual, [string] $Context) {
    if ($Expected -cne $Actual) { throw "${Context}: expected '$Expected', got '$Actual'." }
}

function Get-TextHash([string] $Content) {
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        return [BitConverter]::ToString($hasher.ComputeHash($utf8.GetBytes($Content))).Replace('-', '')
    } finally { $hasher.Dispose() }
}

function Assert-Hash([string] $Expected, [string] $Path) {
    Assert-Equal $Expected (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash $Path
}

function Assert-Absent([string] $Path) {
    Assert-Equal $false (Test-Path -LiteralPath $Path) "Unexpected item '$Path'"
}

function New-TestRelease([string] $FileName, [string] $Version, [switch] $InvalidFileHash, [switch] $ExtraEntry) {
    $skill = "---`nname: guardian`ndescription: Synthetic test skill`nmetadata:`n  version: $Version`n---`n"
    $entries = [ordered]@{
        'guardian/SKILL.md' = $skill
        'guardian/references/notes.md' = "Fixture for Guardian $Version.`r`n"
    }
    $hashes = [ordered]@{}
    $manifest = "version $Version`n"
    foreach ($name in $entries.Keys) {
        $hashes[$name] = Get-TextHash $entries[$name]
        $fileHash = if ($InvalidFileHash -and $name -ceq 'guardian/SKILL.md') { $wrongHash } else { $hashes[$name] }
        $manifest += "$fileHash  $name`n"
    }
    $entries['manifest.txt'] = $manifest
    if ($ExtraEntry) { $entries['guardian/extra.md'] = 'Unlisted file' }

    $zip = Join-Path $packages $FileName
    $file = [IO.File]::Open($zip, 'CreateNew', 'Write', 'None')
    try {
        $archive = [IO.Compression.ZipArchive]::new($file, 'Create', $true, $utf8)
        try {
            foreach ($name in $entries.Keys) {
                $bytes = $utf8.GetBytes($entries[$name])
                $stream = $archive.CreateEntry($name).Open()
                try { $stream.Write($bytes, 0, $bytes.Length) }
                finally { $stream.Dispose() }
            }
        } finally { $archive.Dispose() }
    } finally { $file.Dispose() }
    [pscustomobject]@{ Path = $zip; Version = $Version; Hash = (Get-FileHash -LiteralPath $zip).Hash; Files = $hashes }
}

function New-Discovery([string] $Name) {
    $root = Join-Path $fixture $Name
    $null = [IO.Directory]::CreateDirectory($root)
    $state = "$root.guardian-installer"
    [pscustomobject]@{
        Root = $root
        State = $state
        Target = Join-Path $root 'guardian'
        Receipt = Join-Path $state 'installed.txt'
    }
}

function New-InstallArguments([string] $Action, $Discovery, $Release) {
    $arguments = @{ Action = $Action; DiscoveryRoot = $Discovery.Root; Version = $Release.Version; Sha256 = $Release.Hash }
    if ($Action -in @('Install', 'Update')) { $arguments.PackagePath = $Release.Path }
    return $arguments
}

function Invoke-InstallAction([string] $Action, $Discovery, $Release) {
    $arguments = New-InstallArguments $Action $Discovery $Release
    & $installer @arguments
}

function Assert-Refused([hashtable] $Arguments, [string] $Message) {
    try { $null = & $installer @Arguments }
    catch {
        if ($_.Exception.Message.Contains($Message)) { return $_.Exception.Message }
        throw "Expected '$Message' from $($Arguments.Action), got '$($_.Exception.Message)'."
    }
    throw "Expected $($Arguments.Action) to fail with '$Message'."
}

function Assert-Tree([string] $Root, $Release) {
    $target = Join-Path $Root 'guardian'
    $items = @(Get-ChildItem -LiteralPath $target -Recurse -Force)
    Assert-Equal ($Release.Files.Count + 1) $items.Count "Installed files and references directory in '$target'"
    foreach ($name in $Release.Files.Keys) {
        Assert-Hash $Release.Files[$name] (Join-Path $Root ($name.Replace('/', '\')))
    }
}

function Assert-CachedRelease($Discovery, $Release) {
    Assert-Hash $Release.Hash (Join-Path $Discovery.State ($Release.Hash.ToLowerInvariant() + '.zip'))
}

function Assert-ActiveRelease($Discovery, $Release, $Previous = $null) {
    Assert-Tree $Discovery.Root $Release
    $receiptText = "$($Release.Version) $($Release.Hash.ToLowerInvariant())`r`n"
    if ($Previous) {
        $receiptText += "$($Previous.Version) $($Previous.Hash.ToLowerInvariant())`r`n"
        Assert-CachedRelease $Discovery $Previous
    }
    Assert-Hash (Get-TextHash $receiptText) $Discovery.Receipt
    Assert-CachedRelease $Discovery $Release
}

$temp = [IO.DirectoryInfo]::new([IO.Path]::GetTempPath()).FullName.TrimEnd('\')
$fixture = Join-Path $temp ('guardian-installer-test-' + [Guid]::NewGuid().ToString('N'))
$created = New-Item -Path $fixture -ItemType Directory
try {
    $packages = Join-Path $fixture 'packages'
    $null = [IO.Directory]::CreateDirectory($packages)
    $first = New-TestRelease 'first.zip' '0.1.0-alpha.1'
    $second = New-TestRelease 'second.zip' '0.1.0-alpha.2'

    $upgraded = New-Discovery 'upgrade'
    $null = Invoke-InstallAction Install $upgraded $first
    Assert-ActiveRelease $upgraded $first
    $null = Invoke-InstallAction Update $upgraded $second
    Assert-ActiveRelease $upgraded $second $first
    $null = Assert-Refused (New-InstallArguments Deactivate $upgraded $second) 'Use Rollback for the previous release.'
    Assert-ActiveRelease $upgraded $second $first
    $null = Invoke-InstallAction Rollback $upgraded $first
    Assert-ActiveRelease $upgraded $first $second
    Write-Output 'PASS Install, Update, Rollback and Deactivate refusal with a previous release'

    $invalid = New-Discovery 'invalid'
    $badHash = New-InstallArguments Install $invalid $first
    $badHash.Sha256 = $wrongHash
    $null = Assert-Refused $badHash 'ZIP SHA-256 mismatch'
    $badManifest = New-TestRelease 'bad-manifest.zip' $first.Version -InvalidFileHash
    $null = Assert-Refused (New-InstallArguments Install $invalid $badManifest) 'File SHA-256 mismatch'
    $extraEntry = New-TestRelease 'extra-entry.zip' $first.Version -ExtraEntry
    $null = Assert-Refused (New-InstallArguments Install $invalid $extraEntry) 'Unauthorized ZIP entry'
    Assert-Absent $invalid.Target
    Assert-Absent $invalid.Receipt
    Assert-Equal 0 @(Get-ChildItem -LiteralPath $invalid.State -Filter '*.zip' -Force).Count 'Invalid release cache'
    Write-Output 'PASS Invalid digest, manifest file hash and extra ZIP entry refused'

    $active = New-Discovery 'deactivate [test]'
    $otherSkill = Join-Path $active.Root 'other\SKILL.md'
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($otherSkill))
    [IO.File]::WriteAllText($otherSkill, 'Other skill', $utf8)
    $configuration = Join-Path $active.Root 'config.txt'
    [IO.File]::WriteAllText($configuration, 'Fixture configuration', $utf8)
    $null = Invoke-InstallAction Install $active $first
    $receiptHash = (Get-FileHash -LiteralPath $active.Receipt).Hash
    $deactivate = New-InstallArguments Deactivate $active $first

    $wrongIdentity = New-InstallArguments Deactivate $active $first
    $wrongIdentity.Version = $second.Version
    $null = Assert-Refused $wrongIdentity 'requires the exact active version and trusted SHA-256'
    $wrongIdentity.Version = $first.Version
    $wrongIdentity.Sha256 = $wrongHash
    $null = Assert-Refused $wrongIdentity 'requires the exact active version and trusted SHA-256'
    $unexpectedPackage = New-InstallArguments Deactivate $active $first
    $unexpectedPackage.PackagePath = $first.Path
    $null = Assert-Refused $unexpectedPackage 'Omit -PackagePath.'
    Assert-ActiveRelease $active $first

    $cachedZip = Join-Path $active.State ($first.Hash.ToLowerInvariant() + '.zip')
    [IO.File]::AppendAllText($cachedZip, 'Changed cache bytes', $utf8)
    $modifiedCacheHash = (Get-FileHash -LiteralPath $cachedZip).Hash
    $null = Assert-Refused $deactivate 'ZIP SHA-256 mismatch'
    Assert-Hash $modifiedCacheHash $cachedZip
    Assert-Hash $receiptHash $active.Receipt
    Assert-Tree $active.Root $first
    [IO.File]::Copy($first.Path, $cachedZip, $true)

    $notes = Join-Path $active.Target 'references\notes.md'
    $originalNotes = [IO.File]::ReadAllBytes($notes)
    [IO.File]::WriteAllText($notes, 'Local edit', $utf8)
    $null = Assert-Refused $deactivate 'Modified installation file'
    $null = Assert-Refused (New-InstallArguments Update $active $second) 'Modified installation file'
    Assert-Hash (Get-TextHash 'Local edit') $notes
    Assert-Hash $receiptHash $active.Receipt
    [IO.File]::WriteAllBytes($notes, $originalNotes)
    Assert-ActiveRelease $active $first
    Assert-Equal 0 @(Get-ChildItem -LiteralPath $active.State -Filter 'recovery-*' -Force).Count 'Rejected deactivation recovery directories'

    # Read sharing permits verification but prevents the receipt rename on Windows.
    $receiptLock = [IO.File]::Open($active.Receipt, 'Open', 'Read', 'Read')
    try { $restoreMessage = Assert-Refused $deactivate 'The active installation was restored.' }
    finally { $receiptLock.Dispose() }
    Assert-ActiveRelease $active $first
    $interrupted = @(Get-ChildItem -LiteralPath $active.State -Directory -Filter 'recovery-*')
    Assert-Equal 1 $interrupted.Count 'Recovery directory retained after failed rename'
    Assert-Equal $true $restoreMessage.Contains($interrupted[0].FullName) 'Failed rename diagnostic path'
    Assert-Absent (Join-Path $interrupted[0].FullName 'guardian')
    Assert-Absent (Join-Path $interrupted[0].FullName 'installed.txt')
    Write-Output 'PASS Receipt rename failure restores active files and reports recovery path'

    # Simulate an interruption between the two renames.
    $strandedTree = Join-Path $interrupted[0].FullName 'guardian'
    [IO.Directory]::Move($active.Target, $strandedTree)
    $null = Assert-Refused (New-InstallArguments Install $active $first) 'Unknown or inconsistent installation'
    $null = Assert-Refused $deactivate 'Unknown or inconsistent installation'
    Assert-Absent $active.Target
    Assert-Tree $interrupted[0].FullName $first
    Assert-Hash $receiptHash $active.Receipt
    [IO.Directory]::Move($strandedTree, $active.Target)

    $displacedReceipt = Join-Path $packages 'displaced-receipt.txt'
    [IO.File]::Move($active.Receipt, $displacedReceipt)
    $null = Assert-Refused (New-InstallArguments Install $active $first) 'Unknown or inconsistent installation'
    $null = Assert-Refused $deactivate 'Unknown or inconsistent installation'
    Assert-Tree $active.Root $first
    Assert-Absent $active.Receipt
    Assert-Hash $receiptHash $displacedReceipt
    [IO.File]::Move($displacedReceipt, $active.Receipt)
    Write-Output 'PASS Wrong identity, changed cache and inconsistent tree or receipt refused'

    $result = Invoke-InstallAction Deactivate $active $first
    $recoveries = @(Get-ChildItem -LiteralPath $active.State -Directory -Filter 'recovery-*')
    Assert-Equal 2 $recoveries.Count 'Recovery directories for the failed and successful attempts'
    $recovery = $recoveries | Where-Object { $_.FullName -cne $interrupted[0].FullName }
    Assert-Equal $true $result.Contains($recovery.FullName) 'Reported recovery path'
    Assert-Absent $active.Target
    Assert-Absent $active.Receipt
    Assert-Tree $recovery.FullName $first
    Assert-Hash $receiptHash (Join-Path $recovery.FullName 'installed.txt')
    Assert-CachedRelease $active $first
    $null = Invoke-InstallAction Install $active $first
    Assert-ActiveRelease $active $first
    Assert-Tree $recovery.FullName $first
    Assert-Hash $receiptHash (Join-Path $recovery.FullName 'installed.txt')
    Assert-Hash (Get-TextHash 'Other skill') $otherSkill
    Assert-Hash (Get-TextHash 'Fixture configuration') $configuration
    Write-Output 'PASS Deactivate retains active bytes outside discovery and permits verified reinstallation'

    $cleanup = Get-Item -LiteralPath $fixture -Force
    if ($cleanup -isnot [IO.DirectoryInfo] -or $cleanup.FullName -cne $created.FullName -or
        $cleanup.FullName -cne $fixture -or $cleanup.Parent.FullName -ine $temp -or
        ($cleanup.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Fixture path changed before cleanup.'
    }
    [IO.Directory]::Delete($cleanup.FullName, $true)
} catch {
    Write-Warning "Fixture retained at '$fixture'."
    throw
}
