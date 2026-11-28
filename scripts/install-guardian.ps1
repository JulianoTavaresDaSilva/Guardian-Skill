<#
.SYNOPSIS
Installs, updates, rolls back, recovers or deactivates a local Guardian release on Windows.

.DESCRIPTION
Confirm the skill discovery directory in the destination environment and pass
its absolute path explicitly. The directory must already exist. The installer
uses its guardian child and reserves a sibling named
<discovery-directory>.guardian-installer for its lock, receipts, ZIPs and
staging and recovery. Use a local volume that supports directory and file renames.

Obtain the release version and SHA-256 of the ZIP through a separate trusted
channel for JulianoTavaresDaSilva/Guardian-Skill. The script works offline.

The ZIP contains manifest.txt at its root and the files under guardian/.
All files in the current release format are UTF-8 text without BOM.
The first line of manifest.txt is "version <SemVer>". Each subsequent line is
"<64 hex SHA-256 digits><two spaces>guardian/<relative-file-path>". Hash the
original bytes, including line endings. Use forward slashes. Each path
component starts with an ASCII letter, digit or underscore and may also
contain dots or hyphens. Directory entries are optional and must correspond
to parents of listed files. guardian/SKILL.md uses block frontmatter with
name, a one-line scalar description and a metadata block with a
two-space-indented version. Name must be guardian and version must exactly
match the manifest and the requested release.

Install requires an empty guardian slot. Update requires a verified managed
installation and an explicit version of strictly higher SemVer precedence.
Changes across major and minor series are allowed for packages that meet
the release format described above. Build metadata does not affect
precedence. Rollback takes the exact version and trusted digest of the
immediately previous release. If its cached ZIP is missing, supply the
matching trusted ZIP with -PackagePath. An existing cache entry must still
pass verification. After rollback, the displaced release becomes the
previous release.

Deactivate requires an intact managed installation. Supply the active version
and trusted ZIP digest and omit -PackagePath. Deactivate verifies the current
cached release and installed files, then moves guardian and its complete
receipt to a new recovery-* directory. The cache stays in place. A prior
release in the receipt does not need to be cached for Deactivate.

Install, Update and Rollback stage the new release under the installer lock.
A swap removes the old tree from discovery, saves its receipt, publishes the
new receipt and moves the verified new tree into discovery last. Interruption
can leave the slot empty with the old receipt, without a receipt, or with the
new receipt awaiting activation. These are separate filesystem moves, with no
atomicity or power-loss durability guarantee. Failed swaps retain staging.

Suspend use of Guardian while investigating an interrupted or inconsistent
installation, especially if an older installer left a tree in discovery.
Use the transaction-* directory named in the diagnostic. Read the first
line of its installed.txt receipt (or the state directory's installed.txt
if the transaction has already published its receipt) to identify the
intended release, then obtain that exact version and ZIP digest independently
from your trusted release records. Use Recover -Inspect with that identity
and the exact transaction directory name to check the observed phase before
recovering. Remove -Inspect to finish activating the intended release.
Recover checks the receipts, cached ZIPs and whole trees before moving them.
It can also finish an alpha.2 swap with matching staged receipt and tree
evidence. It retains displaced files and receipts, and can be repeated
against the same verified installation after completion.

Missing, ambiguous or altered evidence requires authorized review. Keep the
state directory under operator control and preserve its contents. Do not
edit receipts. An interrupted Deactivate may leave guardian in recovery-*
with its receipt still at the state root. Preserve both for operator review.

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Install -DiscoveryRoot C:\Test\skills -PackagePath C:\Releases\guardian.zip -Version 0.1.0-alpha.1 -Sha256 $trustedHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Update -DiscoveryRoot C:\Test\skills -PackagePath C:\Releases\guardian-next.zip -Version 1.0.0 -Sha256 $trustedNewHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Rollback -DiscoveryRoot C:\Test\skills -Version 0.1.0-alpha.1 -Sha256 $trustedHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Rollback -DiscoveryRoot C:\Test\skills -Version 0.1.0-alpha.1 -Sha256 $trustedHash -PackagePath C:\Releases\guardian.zip

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Deactivate -DiscoveryRoot C:\Test\skills -Version 0.1.0-alpha.1 -Sha256 $trustedHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Recover -DiscoveryRoot C:\Test\skills -TransactionId $transactionName -Version 1.0.0 -Sha256 $trustedNewHash -Inspect

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Recover -DiscoveryRoot C:\Test\skills -TransactionId $transactionName -Version 1.0.0 -Sha256 $trustedNewHash

.PARAMETER PackagePath
Trusted ZIP for Install or Update, or for Rollback when the previous ZIP is missing from the cache.

.PARAMETER TransactionId
Exact transaction-* directory name in the installer state directory. Required for Recover.

.PARAMETER Inspect
Verify a Recover request and report the phase without moving files.
#>

#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Install', 'Update', 'Rollback', 'Deactivate', 'Recover')]
    [string] $Action,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string] $DiscoveryRoot,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string] $Version,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('\A[0-9a-fA-F]{64}\z')]
    [string] $Sha256,

    [ValidateNotNullOrEmpty()]
    [string] $PackagePath,

    [ValidateScript({ $_ -cmatch '\Atransaction-[a-f0-9]{32}\z' })]
    [string] $TransactionId,

    [switch] $Inspect
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$utf8 = [Text.UTF8Encoding]::new($false, $true)
$ignoreCase = [StringComparer]::OrdinalIgnoreCase
$ordinal = [StringComparer]::Ordinal
$semVer = '\A(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?\z'

function Get-ReleaseVersion([string] $Value) {
    $parts = [regex]::Match($Value, $semVer)
    if (-not $parts.Success -or $parts.Groups[4].Value -cmatch '(?:\A|\.)0[0-9]+(?:\.|\z)') {
        throw "Invalid SemVer release version '$Value'."
    }
    return $parts
}

function Compare-NumericIdentifier([string] $Left, [string] $Right) {
    if ($Left.Length -ne $Right.Length) { return ($Left.Length - $Right.Length) }
    return $ordinal.Compare($Left, $Right)
}

function Compare-ReleaseVersion($Left, $Right) {
    for ($index = 1; $index -le 3; $index++) {
        $difference = Compare-NumericIdentifier $Left.Groups[$index].Value $Right.Groups[$index].Value
        if ($difference -ne 0) { return $difference }
    }
    $leftPre = $Left.Groups[4].Value
    $rightPre = $Right.Groups[4].Value
    if ($ordinal.Equals($leftPre, $rightPre)) { return 0 }
    if (-not $leftPre) { return 1 }
    if (-not $rightPre) { return -1 }

    $leftIds = $leftPre -split '\.'
    $rightIds = $rightPre -split '\.'
    for ($index = 0; $index -lt [Math]::Min($leftIds.Length, $rightIds.Length); $index++) {
        $leftId = $leftIds[$index]
        $rightId = $rightIds[$index]
        $leftNumeric = $leftId -cmatch '\A[0-9]+\z'
        $rightNumeric = $rightId -cmatch '\A[0-9]+\z'
        if ($leftNumeric -and $rightNumeric) {
            $difference = Compare-NumericIdentifier $leftId $rightId
        } elseif ($leftNumeric -ne $rightNumeric) {
            if ($leftNumeric) { return -1 }
            return 1
        } else {
            $difference = $ordinal.Compare($leftId, $rightId)
        }
        if ($difference -ne 0) { return $difference }
    }
    return ($leftIds.Length - $rightIds.Length)
}

function Find-PathItem([string] $Path) {
    try { Get-Item -LiteralPath $Path -Force }
    catch [System.Management.Automation.ItemNotFoundException] { }
}

function Assert-RegularItem($Item, [bool] $Directory) {
    if ($Item -isnot [IO.FileSystemInfo] -or ($Item -is [IO.DirectoryInfo]) -ne $Directory -or
        ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Expected a regular filesystem item without a symlink, junction or other reparse point.'
    }
}

function Get-LocalDirectory([string] $Path) {
    $native = $Path.Replace('/', '\')
    if ($native -notmatch '\A[A-Z]:\\') {
        throw "Expected an absolute local Windows directory path. Received '$Path'."
    }
    $current = $native.Substring(0, 3)
    $drive = [IO.DriveInfo]::new($current)
    if ($drive.DriveType -notin @('Fixed', 'Removable', 'Ram')) {
        throw "Directory must be on a local volume. Received '$Path'."
    }
    Assert-RegularItem (Find-PathItem $current) $true
    $relative = $native.Substring(3).TrimEnd('\')
    if (-not $relative) { return $current }
    foreach ($part in ($relative -split '\\')) {
        if ($part -match '[. ]\z|[:*?"<>|\x00-\x1f]' -or -not $part) {
            throw "Ambiguous directory path '$Path'."
        }
        # Match the actual name so that a short-name alias cannot choose another lock.
        $item = Get-ChildItem -LiteralPath $current -Force -Filter $part |
            Where-Object { $ignoreCase.Equals($_.Name, $part) }
        if (@($item).Count -ne 1) { throw "Directory component '$part' was not found in '$current'." }
        try { Assert-RegularItem $item $true }
        catch { throw "Unsafe directory '$($item.FullName)'. $($_.Exception.Message)" }
        $current = $item.FullName
    }
    return $current
}

function ConvertFrom-ReleaseText([byte[]] $Bytes, [string] $Path) {
    try { $decoded = $utf8.GetString($Bytes) }
    catch { throw "'$Path' must be valid UTF-8." }
    if ($decoded.StartsWith([string][char]0xFEFF, [StringComparison]::Ordinal) -or
        $decoded.Contains([string][char]0)) {
        throw "'$Path' must be UTF-8 text without a BOM or NUL bytes."
    }
    return $decoded
}

function Read-ZipBytes($Entry) {
    $source = $Entry.Open()
    $buffer = [IO.MemoryStream]::new()
    try {
        $source.CopyTo($buffer)
        if ($buffer.Length -ne $Entry.Length) { throw "Invalid ZIP length for '$($Entry.FullName)'." }
        return ,$buffer.ToArray()
    } finally {
        $buffer.Dispose()
        $source.Dispose()
    }
}

function Assert-SkillMetadata([string] $Text, [string] $ExpectedVersion) {
    $header = [regex]::Match($Text, '\A---\r?\n(?<fields>[\s\S]*?)\r?\n---(?:\r?\n|\z)')
    if (-not $header.Success) { throw 'Missing block frontmatter in guardian/SKILL.md.' }
    $fields = $header.Groups['fields'].Value -split '\r?\n'
    $seen = [Collections.Generic.HashSet[string]]::new($ordinal)
    for ($index = 0; $index -lt $fields.Length; $index++) {
        $key = [regex]::Match($fields[$index], '\A(name|description|metadata):').Groups[1].Value
        if (-not $key -or -not $seen.Add($key)) { throw 'Invalid or duplicate SKILL.md frontmatter field.' }
        switch ($key) {
            'name' {
                if ($fields[$index] -cnotmatch '\Aname: (guardian|"guardian"|''guardian'')\z') {
                    throw 'SKILL.md name must be guardian.'
                }
            }
            'description' {
                $scalar = '\A(?:[\p{L}\p{N}](?:(?!:\s|\s#)[^\p{Cc}\u2028\u2029])*|"(?:[^"\\\p{Cc}\u2028\u2029]|\\["\\])+"|''(?:[^''\p{Cc}\u2028\u2029]|'''')+'')\z'
                if ($fields[$index] -cnotmatch '\Adescription: ' -or
                    $fields[$index].Substring('description: '.Length) -cnotmatch $scalar) {
                    throw 'SKILL.md requires a one-line scalar description.'
                }
            }
            'metadata' {
                if ($fields[$index] -cne 'metadata:' -or $index + 1 -ge $fields.Length) {
                    throw 'SKILL.md requires a metadata version field.'
                }
                $index++
                $expected = [regex]::Escape($ExpectedVersion)
                if ($fields[$index] -cnotmatch "\A  version: ($expected|""$expected""|'$expected')\z") {
                    throw 'SKILL.md metadata.version does not match the release version.'
                }
            }
        }
    }
    if ($seen.Count -ne 3) { throw 'SKILL.md requires name, description and metadata.' }
}

function Read-Manifest([string] $Text, [string] $ExpectedVersion) {
    $lines = ($Text -replace '\r?\n\z', '') -split '\r?\n'
    if (-not $ordinal.Equals($lines[0], "version $ExpectedVersion")) {
        throw 'Manifest version does not match the requested release version.'
    }
    $hashes = [Collections.Generic.Dictionary[string,string]]::new($ordinal)
    $paths = [Collections.Generic.Dictionary[string,string]]::new($ignoreCase)
    for ($index = 1; $index -lt $lines.Length; $index++) {
        $record = [regex]::Match($lines[$index], '\A([0-9A-Fa-f]{64})  (guardian/(?:[A-Za-z0-9_][A-Za-z0-9._-]*/)*[A-Za-z0-9_][A-Za-z0-9._-]*)\z')
        if (-not $record.Success) { throw "Invalid manifest record at line $($index + 1)." }
        $path = $record.Groups[2].Value
        foreach ($component in $path.Split('/')) {
            if ($component -match '\.\z|\A(?:CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])(?:\.|\z)') {
                throw "Unsafe Windows path '$path'."
            }
        }
        if ($paths.ContainsKey($path)) { throw "Duplicate or ambiguous manifest path '$path'." }
        $hashes.Add($path, $record.Groups[1].Value)
        $paths.Add($path, $path)
        $parent = $path.Substring(0, $path.LastIndexOf('/'))
        while ($parent) {
            if ($paths.ContainsKey($parent) -and -not $ordinal.Equals($paths[$parent], "$parent/")) {
                throw "Conflicting manifest directory '$parent'."
            }
            $paths[$parent] = "$parent/"
            $separator = $parent.LastIndexOf('/')
            if ($separator -lt 0) { break }
            $parent = $parent.Substring(0, $separator)
        }
    }
    if (-not $hashes.ContainsKey('guardian/SKILL.md')) { throw 'Manifest requires guardian/SKILL.md.' }
    return @{ Hashes = $hashes; Paths = $paths }
}

function Expand-VerifiedRelease([string] $ZipPath, $Release, [string] $Destination) {
    $zipItem = Find-PathItem $ZipPath
    Assert-RegularItem $zipItem $false
    $file = [IO.File]::Open($ZipPath, 'Open', 'Read', 'Read')
    try {
        if ((Get-FileHash -InputStream $file -Algorithm SHA256).Hash -ine $Release.Hash) {
            throw "ZIP SHA-256 mismatch for '$ZipPath'."
        }
        $file.Position = 0
        $archive = [IO.Compression.ZipArchive]::new($file, 'Read', $true, $utf8)
        try {
            $manifestEntry = $archive.GetEntry('manifest.txt')
            if ($null -eq $manifestEntry) { throw 'Missing root manifest.txt.' }
            $manifestText = ConvertFrom-ReleaseText (Read-ZipBytes $manifestEntry) 'manifest.txt'
            $manifest = Read-Manifest $manifestText $Release.Version
            $entries = [Collections.Generic.HashSet[string]]::new($ignoreCase)
            $fileCount = 0
            foreach ($entry in $archive.Entries) {
                $name = $entry.FullName
                $key = $name.TrimEnd('/')
                $directory = $name.EndsWith('/', [StringComparison]::Ordinal)
                $unixType = ($entry.ExternalAttributes -shr 16) -band 0xF000
                $expectedType = if ($directory) { 0x4000 } else { 0x8000 }
                if (($unixType -ne 0 -and $unixType -ne $expectedType) -or
                    ($entry.ExternalAttributes -band 0x400) -or
                    ($directory -and $entry.Length -ne 0) -or
                    (-not $directory -and ($entry.ExternalAttributes -band 0x10))) {
                    throw "Unsupported ZIP entry type '$name'."
                }
                if (-not $entries.Add($key)) { throw "Duplicate or ambiguous ZIP entry '$name'." }
                if ($ordinal.Equals($name, 'manifest.txt')) { continue }
                if (-not $manifest.Paths.ContainsKey($key) -or -not $ordinal.Equals($name, $manifest.Paths[$key])) {
                    throw "Unauthorized ZIP entry '$name'."
                }
                if (-not $directory) { $fileCount++ }
            }
            if ($fileCount -ne $manifest.Hashes.Count) { throw 'ZIP is missing files declared in the manifest.' }

            $hasher = [Security.Cryptography.SHA256]::Create()
            try {
                foreach ($name in $manifest.Hashes.Keys) {
                    $bytes = Read-ZipBytes ($archive.GetEntry($name))
                    $hash = [BitConverter]::ToString($hasher.ComputeHash($bytes)).Replace('-', '')
                    if ($hash -ine $manifest.Hashes[$name]) { throw "File SHA-256 mismatch for '$name'." }
                    $decoded = ConvertFrom-ReleaseText $bytes $name
                    if ($name -ceq 'guardian/SKILL.md') { Assert-SkillMetadata $decoded $Release.Version }
                    if ($Destination) {
                        $outputPath = Join-Path $Destination ($name.Replace('/', '\'))
                        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($outputPath))
                        [IO.File]::WriteAllBytes($outputPath, $bytes)
                    }
                }
            } finally { $hasher.Dispose() }
            return $manifest
        } finally { $archive.Dispose() }
    } finally { $file.Dispose() }
}

function Assert-InstalledFiles([string] $Directory, [string] $Relative, $Manifest) {
    foreach ($item in (Get-ChildItem -LiteralPath $Directory -Force)) {
        $relativePath = "$Relative/$($item.Name)"
        $expected = if ($item.PSIsContainer) { "$relativePath/" } else { $relativePath }
        Assert-RegularItem $item $item.PSIsContainer
        if (-not $Manifest.Paths.ContainsKey($relativePath) -or
            -not $ordinal.Equals($expected, $Manifest.Paths[$relativePath])) {
            throw "Unknown or modified installation entry '$relativePath'."
        }
        [void]$Manifest.Paths.Remove($relativePath)
        if ($item.PSIsContainer) {
            Assert-InstalledFiles $item.FullName $relativePath $Manifest
        } elseif ((Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -ine $Manifest.Hashes[$relativePath]) {
            throw "Modified installation file '$relativePath'."
        }
    }
}

function Assert-ManagedRelease([string] $Directory, [string] $ZipPath, $Release) {
    Assert-RegularItem (Find-PathItem $Directory) $true
    if ($null -eq (Find-PathItem $ZipPath)) {
        throw "Missing verified cache ZIP '$ZipPath' for $($Release.Version). Locate the ZIP with SHA-256 $($Release.Hash)."
    }
    $manifest = Expand-VerifiedRelease $ZipPath $Release ''
    Assert-InstalledFiles $Directory 'guardian' $manifest
    if ($manifest.Paths.Count -ne 1) { throw "Managed installation '$Directory' is missing files or directories." }
}

function Read-InstalledState([string] $Path) {
    $receipt = Find-PathItem $Path
    if ($null -eq $receipt) { return }
    Assert-RegularItem $receipt $false
    $content = ConvertFrom-ReleaseText ([IO.File]::ReadAllBytes($Path)) $Path
    $lines = ($content -replace '\r?\n\z', '') -split '\r?\n'
    if ($lines.Count -gt 2) { throw "Invalid installed.txt receipt at '$Path'." }
    foreach ($line in $lines) {
        $parts = [regex]::Match($line, '\A([^ ]+) ([a-f0-9]{64})\z')
        if (-not $parts.Success) { throw "Invalid installed.txt receipt at '$Path'." }
        $releaseVersion = $parts.Groups[1].Value
        $parsed = Get-ReleaseVersion $releaseVersion
        [pscustomobject]@{ Version = $releaseVersion; Hash = $parts.Groups[2].Value; Parsed = $parsed }
    }
}

function Assert-StateDirectory([string] $Path) {
    foreach ($item in (Get-ChildItem -LiteralPath $Path -Force)) {
        if ($item.Name -cmatch '\A(?:transaction|recovery)-[a-f0-9]{32}\z') {
            Assert-RegularItem $item $true
        } elseif ($item.Name -cmatch '\A(?:installer\.lock|installed\.txt|[a-f0-9]{64}\.zip)\z') {
            Assert-RegularItem $item $false
        } else {
            throw "Unrecognized installer state entry '$($item.FullName)'."
        }
    }
}

function Get-ReceiptHash([string] $Path) {
    $item = Find-PathItem $Path
    if ($null -eq $item) { return '-' }
    Assert-RegularItem $item $false
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-SwapPaths([string] $Path) {
    return @{
        StagedTree = Join-Path $Path 'guardian'
        DisplacedTree = Join-Path $Path 'displaced'
        StagedReceipt = Join-Path $Path 'installed.txt'
        SavedReceipt = Join-Path $Path 'previous-receipt.txt'
        Pending = Join-Path $Path 'pending.txt'
        Completed = Join-Path $Path 'completed.txt'
        Restored = Join-Path $Path 'restored.txt'
    }
}

function Write-SwapRecord($Paths, [string] $NextHash, [string] $PriorHash) {
    $bytes = $utf8.GetBytes("guardian-swap-v1 $NextHash $PriorHash`r`n")
    $file = [IO.File]::Open($Paths.Pending, 'CreateNew', 'Write', 'None')
    try {
        $file.Write($bytes, 0, $bytes.Length)
        $file.Flush($true)
    } finally { $file.Dispose() }
}

function Publish-Swap($Paths, [string] $HideAt, [switch] $SaveReceipt, [switch] $PublishReceipt, [switch] $Activate) {
    if ($HideAt) { [IO.Directory]::Move($target, $HideAt) }
    if ($SaveReceipt) { [IO.File]::Move($receiptPath, $Paths.SavedReceipt) }
    if ($PublishReceipt) { [IO.File]::Move($Paths.StagedReceipt, $receiptPath) }
    if ($Activate) { [IO.Directory]::Move($Paths.StagedTree, $target) }
}

function Restore-FailedSwap($Paths, $Prior, [string] $PriorHash, [string] $NextHash) {
    $liveHash = Get-ReceiptHash $receiptPath
    $savedHash = Get-ReceiptHash $Paths.SavedReceipt
    $hasTarget = $null -ne (Find-PathItem $target)
    if ($hasTarget) {
        if ($null -eq $Prior -or $liveHash -cne $PriorHash -or $savedHash -cne '-' -or
            $null -ne (Find-PathItem $Paths.DisplacedTree)) {
            throw "Cannot verify the original discovery state at '$target'. Suspend use of Guardian."
        }
        Assert-ManagedRelease $target (Join-Path $state "$($Prior.Hash).zip") $Prior
        return
    }
    $published = $liveHash -ceq $NextHash
    if ($published) {
        if ((Get-ReceiptHash $Paths.StagedReceipt) -cne '-') { throw 'Ambiguous staged receipt during restoration.' }
        [IO.File]::Move($receiptPath, $Paths.StagedReceipt)
        $liveHash = '-'
    }
    if ($null -eq $Prior) {
        if ($liveHash -cne '-' -or $savedHash -cne '-' -or $null -ne (Find-PathItem $Paths.DisplacedTree)) {
            throw 'Unexpected prior state during initial installation restoration.'
        }
        return
    }
    if (($liveHash -cne $PriorHash -or $savedHash -cne '-') -and
        ($liveHash -cne '-' -or $savedHash -cne $PriorHash)) {
        throw 'Cannot verify the original receipt for restoration.'
    }
    Assert-ManagedRelease $Paths.DisplacedTree (Join-Path $state "$($Prior.Hash).zip") $Prior
    if ($liveHash -ceq '-') { [IO.File]::Move($Paths.SavedReceipt, $receiptPath) }
    if ((Get-ReceiptHash $receiptPath) -cne $PriorHash) { throw 'Restored receipt failed verification.' }
    [IO.Directory]::Move($Paths.DisplacedTree, $target)
}

function Get-PendingSwaps([bool] $CompleteSlot) {
    foreach ($directory in (Get-ChildItem -LiteralPath $state -Directory -Filter 'transaction-*' -Force)) {
        $paths = Get-SwapPaths $directory.FullName
        $completed = $null -ne (Find-PathItem $paths.Completed)
        $restored = $null -ne (Find-PathItem $paths.Restored)
        $hasStagedReceipt = $null -ne (Find-PathItem $paths.StagedReceipt)
        $hasBackup = $null -ne (Find-PathItem $paths.DisplacedTree) -or $null -ne (Find-PathItem $paths.SavedReceipt)
        # Alpha.2 has no swap record. A staged receipt or stranded backup can identify its attempt.
        if ($null -ne (Find-PathItem $paths.Pending) -or
            ($completed -and $restored) -or
            ($restored -and $hasBackup) -or
            ($hasStagedReceipt -and -not $restored) -or
            ($hasBackup -and -not ($CompleteSlot -or $completed))) {
            $directory
        }
    }
}

function Get-IncompleteDeactivations {
    foreach ($directory in (Get-ChildItem -LiteralPath $state -Directory -Filter 'recovery-*' -Force)) {
        $hasTree = $null -ne (Find-PathItem (Join-Path $directory.FullName 'guardian'))
        $hasReceipt = $null -ne (Find-PathItem (Join-Path $directory.FullName 'installed.txt'))
        if ($hasTree -ne $hasReceipt) { $directory }
    }
}

function Invoke-RecoverSwap([string] $Directory, $RequestedRelease) {
    Assert-RegularItem (Find-PathItem $Directory) $true
    $paths = Get-SwapPaths $Directory
    foreach ($item in (Get-ChildItem -LiteralPath $Directory -Force)) {
        if ($item.Name -cmatch '\A(?:guardian|displaced)\z') {
            Assert-RegularItem $item $true
        } elseif ($item.Name -cmatch '\A(?:candidate\.zip|installed\.txt|previous-receipt\.txt|pending\.txt|completed\.txt|restored\.txt)\z') {
            Assert-RegularItem $item $false
        } else {
            throw "Unrecognized transaction entry '$($item.FullName)'."
        }
    }
    $pending = $null -ne (Find-PathItem $paths.Pending)
    $completed = $null -ne (Find-PathItem $paths.Completed)
    if (($pending -and $completed) -or $null -ne (Find-PathItem $paths.Restored)) {
        throw 'Transaction was restored or has conflicting swap records.'
    }
    $liveHash = Get-ReceiptHash $receiptPath
    $stagedHash = Get-ReceiptHash $paths.StagedReceipt
    $savedHash = Get-ReceiptHash $paths.SavedReceipt
    $published = $stagedHash -ceq '-'
    if ($published -and -not ($pending -or $completed)) {
        throw 'No transaction record or staged receipt identifies the intended release.'
    }
    if (-not $published -and $liveHash -cne '-' -and $savedHash -cne '-') {
        throw 'Ambiguous prior receipts in discovery state and staging.'
    }
    $nextReceipt = if ($published) { $receiptPath } else { $paths.StagedReceipt }
    $nextHash = if ($published) { $liveHash } else { $stagedHash }
    $priorReceipt = if ($savedHash -cne '-') { $paths.SavedReceipt } elseif (-not $published) { $receiptPath }
    $priorHash = if ($savedHash -cne '-') { $savedHash } elseif (-not $published) { $liveHash } else { '-' }
    if ($pending -or $completed) {
        $record = if ($pending) { $paths.Pending } else { $paths.Completed }
        $recordText = ConvertFrom-ReleaseText ([IO.File]::ReadAllBytes($record)) $record
        if ($recordText -cne "guardian-swap-v1 $nextHash $priorHash`r`n") {
            throw "Receipt fingerprints do not match '$record'."
        }
    }
    $next = @(Read-InstalledState $nextReceipt)
    if ($next.Count -eq 0 -or $next[0].Version -cne $RequestedRelease.Version -or
        $next[0].Hash -cne $RequestedRelease.Hash) {
        throw "Recover requires the exact intended version and trusted SHA-256 in '$nextReceipt'."
    }
    $hasTarget = $null -ne (Find-PathItem $target)
    if ($hasTarget) { Assert-DiscoveryTree (Find-PathItem $target) }
    $hasStagedTree = $null -ne (Find-PathItem $paths.StagedTree)
    $hasDisplacedTree = $null -ne (Find-PathItem $paths.DisplacedTree)
    $targetIsPrior = $false
    if ($next.Count -eq 2) {
        if ($priorHash -ceq '-') { throw 'The prior receipt is missing.' }
        $prior = @(Read-InstalledState $priorReceipt)
        if ($prior.Count -eq 0 -or $prior[0].Version -cne $next[1].Version -or $prior[0].Hash -cne $next[1].Hash) {
            throw "Prior release in '$priorReceipt' does not match the intended receipt history."
        }
        if (-not $hasDisplacedTree) {
            if ($published -or -not ($hasTarget -and $hasStagedTree)) {
                throw 'The prior tree is missing or its location is ambiguous.'
            }
            $targetIsPrior = $true
        }
        $priorTree = if ($targetIsPrior) { $target } else { $paths.DisplacedTree }
        Assert-ManagedRelease $priorTree (Join-Path $state "$($prior[0].Hash).zip") $prior[0]
    } elseif ($priorHash -cne '-' -or $hasDisplacedTree) {
        throw 'Unexpected prior receipt or tree for an initial installation.'
    }
    $targetIsNext = $hasTarget -and -not $targetIsPrior
    if ($targetIsNext -eq $hasStagedTree -or ($completed -and -not ($published -and $targetIsNext))) {
        throw 'The intended tree is missing or its location is ambiguous.'
    }
    $nextTree = if ($targetIsNext) { $target } else { $paths.StagedTree }
    $cached = Join-Path $state "$($RequestedRelease.Hash).zip"
    $candidate = Join-Path $Directory 'candidate.zip'
    $hasCandidate = $null -ne (Find-PathItem $candidate)
    $restoreCache = $hasCandidate -and $null -eq (Find-PathItem $cached)
    $zip = if ($restoreCache) { $candidate } else { $cached }
    Assert-ManagedRelease $nextTree $zip $RequestedRelease
    if ($hasCandidate -and -not $restoreCache -and
        (Get-FileHash -LiteralPath $candidate -Algorithm SHA256).Hash -ine $RequestedRelease.Hash) {
        throw "Staged ZIP '$candidate' failed SHA-256 validation."
    }

    $phase = if ($published -and $targetIsNext) { 'intended release already active' }
        elseif ($targetIsNext) { 'legacy tree in discovery awaiting its receipt' }
        elseif ($targetIsPrior -and $liveHash -ceq '-') { 'legacy prior tree in discovery with its receipt in staging' }
        elseif ($targetIsPrior) { 'prior release active and intended release staged' }
        elseif ($published) { 'intended receipt published and discovery slot empty' }
        elseif ($liveHash -cne '-') { 'prior receipt still published and discovery slot empty' }
        else { 'discovery slot empty, awaiting intended receipt' }
    if ($Inspect) {
        Write-Output "Recover verified Guardian $($RequestedRelease.Version) at phase '$phase' in '$Directory'."
        return
    }
    if ($restoreCache) {
        [IO.File]::Move($candidate, $cached)
        if ((Get-FileHash -LiteralPath $cached -Algorithm SHA256).Hash -ine $RequestedRelease.Hash) {
            throw "Recovered cache ZIP '$cached' failed SHA-256 validation."
        }
    }
    if (-not $completed) {
        if (-not $pending) { Write-SwapRecord $paths $nextHash $priorHash }
        $hideAt = if ($targetIsPrior) { $paths.DisplacedTree } elseif ($targetIsNext -and -not $published) { $paths.StagedTree }
        Publish-Swap -Paths $paths -HideAt $hideAt -SaveReceipt:(-not $published -and $liveHash -cne '-') `
            -PublishReceipt:(-not $published) -Activate:($hasStagedTree -or [bool]$hideAt)
        [IO.File]::Move($paths.Pending, $paths.Completed)
    }
    Write-Output "Recover complete. Guardian $($RequestedRelease.Version) at '$target'. Evidence retained at '$Directory'."
}

function Assert-DiscoveryTree($Item) {
    Assert-RegularItem $Item $true
    if ($Item.Name -cne 'guardian') { throw "Unexpected installation name '$($Item.Name)'." }
}

if ($Action -in @('Recover', 'Deactivate') -and $PackagePath) {
    throw "$Action uses the saved release ZIP. Omit -PackagePath."
}
if ($Action -in @('Install', 'Update') -and -not $PackagePath) {
    throw 'Supply -PackagePath for Install or Update.'
}
if ($Action -eq 'Recover') {
    if (-not $TransactionId) { throw 'Supply the exact -TransactionId for Recover.' }
} elseif ($TransactionId -or $Inspect) {
    throw 'Use -TransactionId and -Inspect with Recover.'
}
$requested = [pscustomobject]@{
    Version = $Version
    Hash = $Sha256.ToLowerInvariant()
    Parsed = Get-ReleaseVersion $Version
}
Add-Type -AssemblyName System.IO.Compression
$root = Get-LocalDirectory $DiscoveryRoot
if ($root -eq [IO.Path]::GetPathRoot($root)) { throw 'DiscoveryRoot must be a directory below the volume root.' }
$target = Join-Path $root 'guardian'
$state = "$root.guardian-installer"
$receiptPath = Join-Path $state 'installed.txt'
$stateItem = Find-PathItem $state
if ($null -eq $stateItem) {
    $targetItem = Find-PathItem $target
    if ($null -ne $targetItem) {
        throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian and preserve the tree. Expected managed state at '$state'."
    }
    if ($Action -ne 'Install') { throw "No managed Guardian installation at '$target'." }
    $stateItem = [IO.Directory]::CreateDirectory($state)
}
try {
    Assert-RegularItem $stateItem $true
    Assert-StateDirectory $state
} catch {
    throw "Unknown or inconsistent state at '$state'. Suspend use of Guardian and preserve the state. $($_.Exception.Message)"
}

try {
    $lock = [IO.File]::Open((Join-Path $state 'installer.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
} catch {
    throw "Could not lock '$state'. Check for another installer operation or a filesystem error. $($_.Exception.Message)"
}
$transaction = $null
try {
    Assert-StateDirectory $state
    try {
        $priorHash = Get-ReceiptHash $receiptPath
        $installed = @(Read-InstalledState $receiptPath)
    } catch {
        throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian and preserve '$state'. $($_.Exception.Message)"
    }
    $current = if ($installed.Count -gt 0) { $installed[0] }
    $targetItem = Find-PathItem $target
    $pending = @(Get-PendingSwaps ($null -ne $targetItem -and $null -ne $current))
    $deactivations = @(Get-IncompleteDeactivations)
    if ($deactivations.Count) {
        throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian. Preserve the incomplete deactivation and its receipt for authorized review in '$state' ($($deactivations.Name -join ', '))."
    }
    if ($Action -eq 'Recover') {
        $recoveryPath = Join-Path $state $TransactionId
        try {
            $other = @($pending | Where-Object { $_.Name -cne $TransactionId })
            if ($other.Count) {
                throw "Other pending transactions require operator review: $($other.Name -join ', ')."
            }
            Invoke-RecoverSwap $recoveryPath $requested
        } catch {
            throw "Recover failed at '$recoveryPath'. Suspend use of Guardian and preserve '$state'. $($_.Exception.Message)"
        }
        return
    }
    if ($pending.Count) {
        throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian. Pending transactions in '$state': $($pending.Name -join ', '). See Get-Help for Recover -Inspect."
    }
    if (($null -ne $targetItem) -ne ($null -ne $current)) {
        throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian. Preserve '$state' and the discovery tree for authorized review. Recover requires an identifiable transaction."
    }
    if ($null -ne $current) {
        $currentZip = Join-Path $state "$($current.Hash).zip"
        try {
            Assert-DiscoveryTree $targetItem
            Assert-ManagedRelease $target $currentZip $current
        } catch {
            throw "Unknown or inconsistent installation at '$target'. Suspend use of Guardian and preserve '$state'. $($_.Exception.Message)"
        }
    }
    if ($Action -eq 'Install' -and $null -ne $current) {
        throw "Guardian $($current.Version) is already managed at '$target'. Use Update for a newer compatible release."
    }
    if ($Action -ne 'Install' -and $null -eq $current) { throw "No managed Guardian installation at '$target'." }
    if ($Action -eq 'Update' -and (Compare-ReleaseVersion $requested.Parsed $current.Parsed) -le 0) {
        throw "Update requires higher SemVer precedence than $($current.Version)."
    }
    if ($Action -eq 'Rollback' -and
        ($installed.Count -ne 2 -or $requested.Version -cne $installed[1].Version -or $requested.Hash -cne $installed[1].Hash)) {
        throw 'Rollback requires the exact version and trusted SHA-256 of the previous release.'
    }
    if ($Action -eq 'Deactivate') {
        if ($requested.Version -cne $current.Version -or $requested.Hash -cne $current.Hash) {
            throw 'Deactivate requires the exact active version and trusted SHA-256.'
        }

        $recovery = Join-Path $state ('recovery-' + [Guid]::NewGuid().ToString('N'))
        $recoveredGuardian = Join-Path $recovery 'guardian'
        $recoveredReceipt = Join-Path $recovery 'installed.txt'
        $null = New-Item -Path $recovery -ItemType Directory
        $movedGuardian = $false
        try {
            # An interruption between moves leaves a receipt/tree mismatch.
            if ((Get-ReceiptHash $receiptPath) -cne $priorHash) { throw 'The active receipt changed before deactivation.' }
            [IO.Directory]::Move($target, $recoveredGuardian)
            $movedGuardian = $true
            [IO.File]::Move($receiptPath, $recoveredReceipt)
        } catch {
            $failure = $_.Exception.Message
            if ($movedGuardian) {
                try {
                    Assert-ManagedRelease $recoveredGuardian $currentZip $requested
                    if ((Get-ReceiptHash $receiptPath) -cne $priorHash -or (Get-ReceiptHash $recoveredReceipt) -cne '-') {
                        throw 'Cannot verify the active receipt for restoration.'
                    }
                    [IO.Directory]::Move($recoveredGuardian, $target)
                } catch {
                    throw "Deactivate failed ($failure). Restoration requires operator review at '$recovery' ($($_.Exception.Message))."
                }
                throw "Deactivate failed ($failure). The active installation was restored. Recovery directory retained at '$recovery'."
            }
            throw "Deactivate failed ($failure). Recovery directory retained at '$recovery'."
        }
        Write-Output "Deactivate complete. Guardian $Version moved to recovery at '$recovery'."
        return
    }

    $cachedZip = Join-Path $state "$($requested.Hash).zip"
    if ($Action -eq 'Rollback' -and -not $PackagePath -and $null -eq (Find-PathItem $cachedZip)) {
        throw "Previous release ZIP is missing from '$cachedZip'. Retry Rollback with -PackagePath pointing to the trusted ZIP for $Version (SHA-256 $($requested.Hash))."
    }
    $transaction = Join-Path $state ('transaction-' + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($transaction)
    $paths = Get-SwapPaths $transaction
    $candidateZip = $cachedZip
    if ($PackagePath) {
        $source = Get-Item -LiteralPath $PackagePath -Force
        Assert-RegularItem $source $false
        $sourceDirectory = Get-LocalDirectory $source.DirectoryName
        $candidateZip = Join-Path $transaction 'candidate.zip'
        [IO.File]::Copy((Join-Path $sourceDirectory $source.Name), $candidateZip, $false)
    }
    $null = Expand-VerifiedRelease $candidateZip $requested $transaction

    $cachedItem = Find-PathItem $cachedZip
    if ($null -eq $cachedItem) {
        [IO.File]::Move($candidateZip, $cachedZip)
    }
    Assert-ManagedRelease $paths.StagedTree $cachedZip $requested
    # Recheck the source state after staging and before creating the pending swap.
    if ($null -ne $current) {
        Assert-DiscoveryTree (Find-PathItem $target)
        Assert-ManagedRelease $target $currentZip $current
    } elseif ($null -ne (Find-PathItem $target)) {
        throw "Discovery slot '$target' became occupied during staging."
    }
    if ((Get-ReceiptHash $receiptPath) -cne $priorHash) { throw 'The active receipt changed during staging.' }

    $newState = "$Version $($requested.Hash)" + [Environment]::NewLine
    if ($null -ne $current) { $newState += "$($current.Version) $($current.Hash)" + [Environment]::NewLine }
    [IO.File]::WriteAllText($paths.StagedReceipt, $newState, $utf8)
    $nextHash = Get-ReceiptHash $paths.StagedReceipt
    Write-SwapRecord $paths $nextHash $priorHash
    $hideAt = if ($null -ne $current) { $paths.DisplacedTree }

    try {
        Publish-Swap -Paths $paths -HideAt $hideAt -SaveReceipt:($null -ne $current) -PublishReceipt -Activate
    } catch {
        $failure = $_.Exception.Message
        try {
            Restore-FailedSwap $paths $current $priorHash $nextHash
            [IO.File]::Move($paths.Pending, $paths.Restored)
        } catch {
            throw "Swap failed ($failure). Restoration requires operator review ($($_.Exception.Message)). Suspend use of Guardian. See Get-Help for Recover -Inspect."
        }
        throw "Swap failed ($failure). The previous discovery state was restored."
    }
    try {
        [IO.File]::Move($paths.Pending, $paths.Completed)
        # Clean up only the directory created for this transaction.
        if (-not $ordinal.Equals((Get-LocalDirectory $transaction), $transaction)) {
            throw 'The transaction path changed during the operation.'
        }
        [IO.Directory]::Delete($transaction, $true)
    } catch {
        Write-Warning "Operation committed. Could not clean staging at '$transaction'. $($_.Exception.Message)"
    }
    Write-Output "$Action complete. Guardian $Version at '$target'."
} catch {
    if ($transaction) { throw "Guardian $Action failed. Staging retained at '$transaction'. $($_.Exception.Message)" }
    throw
} finally {
    $lock.Dispose()
}
