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
    if ($Previous) {
        Assert-CachedRelease $Discovery $Previous
    }
    Assert-Hash (Get-TextHash (Get-ReceiptText $Release $Previous)) $Discovery.Receipt
    Assert-CachedRelease $Discovery $Release
}

function Get-ReceiptText($Release, $Previous = $null) {
    $receiptText = "$($Release.Version) $($Release.Hash.ToLowerInvariant())`r`n"
    if ($Previous) { $receiptText += "$($Previous.Version) $($Previous.Hash.ToLowerInvariant())`r`n" }
    return $receiptText
}

function New-InterruptedSwap([string] $Name, $Next, $Prior, [string] $Phase, [switch] $Legacy) {
    $discovery = New-Discovery $Name
    if ($Prior) { $null = Invoke-InstallAction Install $discovery $Prior }
    $transactionName = 'transaction-' + [Guid]::NewGuid().ToString('N')
    $transaction = Join-Path $discovery.State $transactionName
    $null = [IO.Directory]::CreateDirectory($transaction)
    $nextZip = Join-Path $discovery.State ($Next.Hash.ToLowerInvariant() + '.zip')
    [IO.File]::Copy($Next.Path, $nextZip)
    Copy-Item -LiteralPath $seeds[$Next.Version].Target -Destination $transaction -Recurse
    $stagedTree = Join-Path $transaction 'guardian'
    $displacedTree = Join-Path $transaction 'displaced'
    $stagedReceipt = Join-Path $transaction 'installed.txt'
    $savedReceipt = Join-Path $transaction 'previous-receipt.txt'
    $receiptText = Get-ReceiptText $Next $Prior
    [IO.File]::WriteAllText($stagedReceipt, $receiptText, $utf8)
    $priorHash = if ($Prior) { (Get-FileHash -LiteralPath $discovery.Receipt).Hash.ToLowerInvariant() } else { '-' }
    if (-not $Legacy) {
        $nextHash = (Get-TextHash $receiptText).ToLowerInvariant()
        [IO.File]::WriteAllText((Join-Path $transaction 'pending.txt'), "guardian-swap-v1 $nextHash $priorHash`r`n", $utf8)
    }
    if ($Prior -and $Phase -ne 'staged') { [IO.Directory]::Move($discovery.Target, $displacedTree) }
    if ($Prior -and $Phase -in @('receipt-removed', 'published', 'activated', 'legacy-unreceipted')) {
        [IO.File]::Move($discovery.Receipt, $savedReceipt)
    }
    if ($Phase -in @('published', 'activated')) { [IO.File]::Move($stagedReceipt, $discovery.Receipt) }
    if ($Phase -in @('activated', 'legacy-exposed', 'legacy-unreceipted')) {
        [IO.Directory]::Move($stagedTree, $discovery.Target)
    }
    $arguments = New-InstallArguments Recover $discovery $Next
    $arguments.TransactionId = $transactionName
    return [pscustomobject]@{
        Discovery = $discovery; Path = $transaction; Recover = $arguments
        PriorHash = $priorHash.ToUpperInvariant(); StagedReceipt = $stagedReceipt; SavedReceipt = $savedReceipt
        Displaced = $displacedTree; StagedTree = $stagedTree
    }
}

function Assert-RecoverableSwap($Swap, $Next, $Prior, [string] $ExpectedPhase) {
    $blocked = Assert-Refused (New-InstallArguments Install $Swap.Discovery $Next) 'Pending transactions'
    Assert-Equal $true $blocked.Contains($Swap.Recover.TransactionId) 'Pending transaction diagnostic'
    $hadTarget = Test-Path -LiteralPath $Swap.Discovery.Target
    $hadStagedReceipt = Test-Path -LiteralPath $Swap.StagedReceipt
    $Swap.Recover.Inspect = $true
    $arguments = $Swap.Recover
    $inspection = & $installer @arguments
    Assert-Equal $true $inspection.Contains($ExpectedPhase) 'Inspected recovery phase'
    Assert-Equal $hadTarget (Test-Path -LiteralPath $Swap.Discovery.Target) 'Inspection leaves discovery slot untouched'
    Assert-Equal $hadStagedReceipt (Test-Path -LiteralPath $Swap.StagedReceipt) 'Inspection leaves staged receipt untouched'
    $Swap.Recover.Remove('Inspect')
    $result = & $installer @arguments
    Assert-Equal $true $result.Contains('Recover complete.') 'Recovered transaction'
    Assert-ActiveRelease $Swap.Discovery $Next $Prior
    Assert-Absent $Swap.StagedTree
    Assert-Absent $Swap.StagedReceipt
    Assert-Absent (Join-Path $Swap.Path 'pending.txt')
    if ($Prior) {
        Assert-Hash $Swap.PriorHash $Swap.SavedReceipt
        foreach ($name in $Prior.Files.Keys) {
            $file = Join-Path $Swap.Displaced ($name.Substring('guardian/'.Length).Replace('/', '\'))
            Assert-Hash $Prior.Files[$name] $file
        }
    }
    Assert-Equal $result (& $installer @arguments) 'Repeated recovery result'
    Assert-ActiveRelease $Swap.Discovery $Next $Prior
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

    $previousZip = Join-Path $upgraded.State ($first.Hash.ToLowerInvariant() + '.zip')
    [IO.File]::Delete($previousZip)
    $rollback = New-InstallArguments Rollback $upgraded $first
    $missingPrevious = Assert-Refused $rollback "Previous release ZIP is missing from '$previousZip'."
    Assert-Equal $true $missingPrevious.Contains('-PackagePath') 'Rollback missing ZIP diagnostic'
    $rollback.PackagePath = $second.Path
    $null = Assert-Refused $rollback 'ZIP SHA-256 mismatch'
    Assert-Absent $previousZip
    Assert-Tree $upgraded.Root $second
    Assert-Hash (Get-TextHash (Get-ReceiptText $second $first)) $upgraded.Receipt
    Assert-CachedRelease $upgraded $second
    $rollback.PackagePath = $first.Path
    $null = & $installer @rollback
    Assert-ActiveRelease $upgraded $first $second
    $null = Invoke-InstallAction Rollback $upgraded $second
    Assert-ActiveRelease $upgraded $second $first

    [IO.File]::Delete($previousZip)
    $null = Invoke-InstallAction Deactivate $upgraded $second
    $archived = @(Get-ChildItem -LiteralPath $upgraded.State -Directory -Filter 'recovery-*')
    Assert-Equal 1 $archived.Count 'Deactivation after rollback'
    Assert-Tree $archived[0].FullName $second
    Assert-Hash (Get-TextHash (Get-ReceiptText $second $first)) (Join-Path $archived[0].FullName 'installed.txt')
    Assert-Absent $upgraded.Target
    Assert-Absent $upgraded.Receipt
    Assert-Absent $previousZip
    Assert-CachedRelease $upgraded $second
    Write-Output 'PASS Rollback with missing, wrong and restored cache ZIP and Deactivate with rollback history'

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
    $null = Assert-Refused (New-InstallArguments Install $active $first) 'Preserve the incomplete deactivation'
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

    # Hold the real receipt open while the update retires the prior tree and attempts to save the receipt.
    $receiptLock = [IO.File]::Open($active.Receipt, 'Open', 'Read', 'Read')
    try {
        $null = Assert-Refused (New-InstallArguments Update $active $second) 'The previous discovery state was restored.'
    } finally { $receiptLock.Dispose() }
    Assert-ActiveRelease $active $first
    $restoredAttempts = @(Get-ChildItem -LiteralPath $active.State -Directory -Filter 'transaction-*' |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'restored.txt') })
    Assert-Equal 1 $restoredAttempts.Count 'Retained failed update'
    Assert-Tree $restoredAttempts[0].FullName $second
    Assert-Absent (Join-Path $restoredAttempts[0].FullName 'displaced')
    $null = Invoke-InstallAction Update $active $second
    $deactivation = Invoke-InstallAction Deactivate $active $second
    $archivedUpdate = Get-ChildItem -LiteralPath $active.State -Directory -Filter 'recovery-*' |
        Where-Object { $deactivation.Contains($_.FullName) }
    Assert-Tree $archivedUpdate.FullName $second
    Assert-Hash (Get-TextHash (Get-ReceiptText $second $first)) (Join-Path $archivedUpdate.FullName 'installed.txt')
    Assert-Absent $active.Target
    Assert-Absent $active.Receipt
    Assert-CachedRelease $active $first
    Assert-CachedRelease $active $second
    Assert-Hash (Get-TextHash 'Other skill') $otherSkill
    Assert-Hash (Get-TextHash 'Fixture configuration') $configuration
    Write-Output 'PASS Real update rename failure restores the prior release, and Deactivate works after Update'

    $seeds = @{}
    foreach ($release in @($first, $second)) {
        $seeds[$release.Version] = New-Discovery "seed-$($release.Version)"
        $null = Invoke-InstallAction Install $seeds[$release.Version] $release
    }
    $phaseDescriptions = [ordered]@{
        'staged' = 'prior release active and intended release staged'
        'tree-removed' = 'prior receipt still published and discovery slot empty'
        'receipt-removed' = 'discovery slot empty, awaiting intended receipt'
        'published' = 'intended receipt published and discovery slot empty'
        'activated' = 'intended release already active'
    }
    foreach ($phase in $phaseDescriptions.Keys) {
        $swap = New-InterruptedSwap "swap-$phase" $second $first $phase
        Assert-RecoverableSwap $swap $second $first $phaseDescriptions[$phase]
    }
    $swap = New-InterruptedSwap 'rollback-published' $first $second 'published'
    Assert-RecoverableSwap $swap $first $second $phaseDescriptions['published']
    $null = Invoke-InstallAction Rollback $swap.Discovery $second
    Assert-ActiveRelease $swap.Discovery $second $first
    $null = Assert-Refused $swap.Recover 'Receipt fingerprints do not match'
    foreach ($phase in @('staged', 'published')) {
        $swap = New-InterruptedSwap "initial-$phase" $second $null $phase
        $expected = if ($phase -eq 'staged') { $phaseDescriptions['receipt-removed'] } else { $phaseDescriptions['published'] }
        Assert-RecoverableSwap $swap $second $null $expected
    }
    $swap = New-InterruptedSwap 'staged-zip' $second $null 'published'
    $cached = Join-Path $swap.Discovery.State ($second.Hash.ToLowerInvariant() + '.zip')
    $candidate = Join-Path $swap.Path 'candidate.zip'
    [IO.File]::Move($cached, $candidate)
    $installerLock = [IO.File]::Open((Join-Path $swap.Discovery.State 'installer.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    try { $null = Assert-Refused $swap.Recover 'Could not lock' }
    finally { $installerLock.Dispose() }
    $wrong = $swap.Recover.Clone()
    $wrong.Sha256 = $wrongHash
    $null = Assert-Refused $wrong 'requires the exact intended version and trusted SHA-256'
    Assert-Absent $cached
    Assert-Absent $swap.Discovery.Target
    Assert-Hash $second.Hash $candidate
    Assert-RecoverableSwap $swap $second $null $phaseDescriptions['published']
    Assert-Absent $candidate
    Assert-CachedRelease $swap.Discovery $second
    Write-Output 'PASS Recover across staged, retired, unreceipted, published and activated phases, including initial install and rollback'

    foreach ($phase in @('legacy-exposed', 'legacy-unreceipted')) {
        $swap = New-InterruptedSwap $phase $second $first $phase -Legacy
        Assert-RecoverableSwap $swap $second $first 'legacy tree in discovery awaiting its receipt'
    }
    $swap = New-InterruptedSwap 'legacy-initial' $second $null 'legacy-exposed' -Legacy
    Assert-RecoverableSwap $swap $second $null 'legacy tree in discovery awaiting its receipt'

    $swap = New-InterruptedSwap 'legacy-restore' $second $first 'receipt-removed' -Legacy
    [IO.Directory]::Move($swap.Displaced, $swap.Discovery.Target)
    Assert-RecoverableSwap $swap $second $first 'legacy prior tree in discovery with its receipt in staging'

    $swap = New-InterruptedSwap 'legacy-locked' $second $first 'legacy-exposed' -Legacy
    $receiptLock = [IO.File]::Open($swap.Discovery.Receipt, 'Open', 'Read', 'Read')
    try { $null = Assert-Refused $swap.Recover 'Suspend use of Guardian' }
    finally { $receiptLock.Dispose() }
    Assert-Absent $swap.Discovery.Target
    Assert-Tree $swap.Path $second
    Assert-Hash $swap.PriorHash $swap.Discovery.Receipt
    Assert-RecoverableSwap $swap $second $first $phaseDescriptions['tree-removed']
    Write-Output 'PASS Alpha.2 prior-receipt mismatch and unreceipted swaps recover, including a real failed recovery rename'

    $swap = New-InterruptedSwap 'changed-receipt' $second $first 'published'
    [IO.File]::WriteAllText($swap.SavedReceipt, (Get-ReceiptText $first).Replace("`r`n", "`n"), $utf8)
    $savedHash = (Get-FileHash -LiteralPath $swap.SavedReceipt).Hash
    $null = Assert-Refused $swap.Recover 'Receipt fingerprints do not match'
    Assert-Absent $swap.Discovery.Target
    Assert-Tree $swap.Path $second
    Assert-Hash $savedHash $swap.SavedReceipt
    Assert-Hash (Get-TextHash (Get-ReceiptText $second $first)) $swap.Discovery.Receipt

    $swap = New-InterruptedSwap 'changed-legacy-tree' $second $first 'legacy-exposed' -Legacy
    $altered = Join-Path $swap.Discovery.Target 'references\notes.md'
    [IO.File]::WriteAllText($altered, 'Local edit', $utf8)
    $null = Assert-Refused $swap.Recover 'Modified installation file'
    Assert-Hash (Get-TextHash 'Local edit') $altered
    Assert-Hash $swap.PriorHash $swap.Discovery.Receipt
    Assert-Absent (Join-Path $swap.Path 'pending.txt')

    $swap = New-InterruptedSwap 'ambiguous' $second $first 'receipt-removed'
    $otherId = 'transaction-' + [Guid]::NewGuid().ToString('N')
    $other = Join-Path $swap.Discovery.State $otherId
    $null = [IO.Directory]::CreateDirectory($other)
    [IO.File]::Copy($swap.StagedReceipt, (Join-Path $other 'installed.txt'))
    $null = Assert-Refused $swap.Recover "Other pending transactions require operator review: $otherId"
    Assert-Absent $swap.Discovery.Target
    Assert-Absent $swap.Discovery.Receipt
    Assert-Tree $swap.Path $second
    Assert-Hash $swap.PriorHash $swap.SavedReceipt

    $swap = New-InterruptedSwap 'unrecognized' $second $first 'legacy-exposed' -Legacy
    $outsideReceipt = Join-Path $packages 'unrecognized-receipt.txt'
    [IO.File]::Move($swap.StagedReceipt, $outsideReceipt)
    $null = Assert-Refused (New-InstallArguments Update $swap.Discovery $second) 'Suspend use of Guardian'
    $null = Assert-Refused $swap.Recover 'No transaction record or staged receipt'
    Assert-Tree $swap.Discovery.Root $second
    Assert-Hash $swap.PriorHash $swap.Discovery.Receipt
    Assert-Hash (Get-TextHash (Get-ReceiptText $second $first)) $outsideReceipt
    Write-Output 'PASS Changed receipts and trees, ambiguous staging and unrecognized alpha.2 state are preserved and refused'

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
