<#
.SYNOPSIS
Installs, updates, rolls back or deactivates a local Guardian release on Windows.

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
immediately previous release from the local ZIP cache. After rollback, the
displaced release becomes the previous release.

Deactivate requires an intact managed installation whose receipt lists only
the active release. If a previous release is available, use Rollback. Supply
the active version and trusted ZIP digest and omit -PackagePath. Deactivate
verifies the cached release and installed files, then moves guardian and its
receipt to a new recovery directory under the sibling state directory. It
reports that path and leaves the discovery slot available for an explicit
Install with a verified ZIP.

An unmanaged, modified or inconsistent installation requires operator
review. Failed transactions retain staging. If the process is interrupted
during a swap or deactivation, inspect the state directory and any transaction
or recovery directory before retrying. A receipt/tree mismatch stops writes
to the discovery directory. Keep the reserved state directory under operator
control.

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Install -DiscoveryRoot C:\Test\skills -PackagePath C:\Releases\guardian.zip -Version 0.1.0-alpha.1 -Sha256 $trustedHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Update -DiscoveryRoot C:\Test\skills -PackagePath C:\Releases\guardian-next.zip -Version 1.0.0 -Sha256 $trustedNewHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Rollback -DiscoveryRoot C:\Test\skills -Version 0.1.0-alpha.1 -Sha256 $trustedHash

.EXAMPLE
.\scripts\install-guardian.ps1 -Action Deactivate -DiscoveryRoot C:\Test\skills -Version 0.1.0-alpha.1 -Sha256 $trustedHash
#>

#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Install', 'Update', 'Rollback', 'Deactivate')]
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
    [string] $PackagePath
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
    $manifest = Expand-VerifiedRelease $ZipPath $Release ''
    Assert-InstalledFiles $Directory 'guardian' $manifest
    if ($manifest.Paths.Count -ne 1) { throw "Managed installation '$Directory' is missing files or directories." }
}

function Read-InstalledState([string] $Path) {
    $receipt = Find-PathItem $Path
    if ($null -eq $receipt) { return }
    Assert-RegularItem $receipt $false
    $content = ConvertFrom-ReleaseText ([IO.File]::ReadAllBytes($Path)) 'installed.txt'
    $lines = ($content -replace '\r?\n\z', '') -split '\r?\n'
    if ($lines.Count -gt 2) { throw 'Invalid installed.txt receipt.' }
    foreach ($line in $lines) {
        $parts = [regex]::Match($line, '\A([^ ]+) ([a-f0-9]{64})\z')
        if (-not $parts.Success) { throw 'Invalid installed.txt receipt.' }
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

function Switch-InstalledRelease([string] $Target, [string] $Transaction, [string] $ReceiptPath, [bool] $HasCurrent) {
    $stagedGuardian = Join-Path $Transaction 'guardian'
    $displaced = Join-Path $Transaction 'displaced'
    $newReceipt = Join-Path $Transaction 'installed.txt'
    $previousReceipt = Join-Path $Transaction 'previous-receipt.txt'
    $movedCurrent = $false
    $movedNew = $false
    $savedReceipt = $false
    try {
        if ($HasCurrent) {
            [IO.Directory]::Move($Target, $displaced)
            $movedCurrent = $true
        }
        [IO.Directory]::Move($stagedGuardian, $Target)
        $movedNew = $true
        if ($HasCurrent) {
            [IO.File]::Move($ReceiptPath, $previousReceipt)
            $savedReceipt = $true
        }
        [IO.File]::Move($newReceipt, $ReceiptPath)
    } catch {
        $failure = $_.Exception.Message
        $restorationErrors = @()
        try {
            if ($movedNew) { [IO.Directory]::Move($Target, $stagedGuardian) }
            if ($movedCurrent) { [IO.Directory]::Move($displaced, $Target) }
        } catch {
            $restorationErrors += $_.Exception.Message
        }
        try {
            if ($savedReceipt) { [IO.File]::Move($previousReceipt, $ReceiptPath) }
        } catch {
            $restorationErrors += $_.Exception.Message
        }
        if ($restorationErrors.Count) {
            throw "Swap failed ($failure). Restoration requires operator review ($($restorationErrors -join ' / '))."
        }
        throw "Swap failed ($failure). The previous discovery state was restored."
    }
}

if ($Action -in @('Rollback', 'Deactivate')) {
    if ($PackagePath) { throw "$Action uses the saved release ZIP. Omit -PackagePath." }
} elseif (-not $PackagePath) {
    throw 'Supply -PackagePath for Install or Update.'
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
    if ($null -ne $targetItem) { throw "Unknown or inconsistent installation at '$target'. Expected a managed receipt in '$state'." }
    if ($Action -ne 'Install') { throw "No managed Guardian installation at '$target'." }
    $stateItem = [IO.Directory]::CreateDirectory($state)
}
Assert-RegularItem $stateItem $true
Assert-StateDirectory $state

try {
    $lock = [IO.File]::Open((Join-Path $state 'installer.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
} catch {
    throw "Could not lock '$state'. Check for another installer operation or a filesystem error. $($_.Exception.Message)"
}
$transaction = $null
try {
    $installed = @(Read-InstalledState $receiptPath)
    $current = if ($installed.Count -gt 0) { $installed[0] }
    $targetItem = Find-PathItem $target
    if (($null -ne $targetItem) -ne ($null -ne $current)) {
        throw "Unknown or inconsistent installation at '$target'. Inspect '$state' before proceeding."
    }
    if ($null -ne $current) {
        Assert-RegularItem $targetItem $true
        if (-not $ordinal.Equals($targetItem.Name, 'guardian')) { throw "Unexpected installation name '$($targetItem.Name)'." }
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
        if ($installed.Count -ne 1) { throw 'Deactivate requires a single active release. Use Rollback for the previous release.' }
        if ($requested.Version -cne $current.Version -or $requested.Hash -cne $current.Hash) {
            throw 'Deactivate requires the exact active version and trusted SHA-256.'
        }
        $currentZip = Join-Path $state "$($requested.Hash).zip"
        Assert-ManagedRelease $target $currentZip $requested

        $recovery = Join-Path $state ('recovery-' + [Guid]::NewGuid().ToString('N'))
        $recoveredGuardian = Join-Path $recovery 'guardian'
        $recoveredReceipt = Join-Path $recovery 'installed.txt'
        $null = New-Item -Path $recovery -ItemType Directory
        $movedGuardian = $false
        try {
            # An interruption between moves leaves a receipt/tree mismatch.
            [IO.Directory]::Move($target, $recoveredGuardian)
            $movedGuardian = $true
            [IO.File]::Move($receiptPath, $recoveredReceipt)
        } catch {
            $failure = $_.Exception.Message
            if ($movedGuardian) {
                try {
                    Assert-RegularItem (Find-PathItem $recoveredGuardian) $true
                    Assert-ManagedRelease $recoveredGuardian $currentZip $requested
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

    $transaction = Join-Path $state ('transaction-' + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($transaction)
    $cachedZip = Join-Path $state "$($requested.Hash).zip"
    $candidateZip = $cachedZip
    if ($Action -ne 'Rollback') {
        $source = Get-Item -LiteralPath $PackagePath -Force
        Assert-RegularItem $source $false
        $sourceDirectory = Get-LocalDirectory $source.DirectoryName
        $candidateZip = Join-Path $transaction 'candidate.zip'
        [IO.File]::Copy((Join-Path $sourceDirectory $source.Name), $candidateZip, $false)
    }
    $null = Expand-VerifiedRelease $candidateZip $requested $transaction

    if ($null -ne $current) {
        $currentZip = Join-Path $state "$($current.Hash).zip"
        Assert-ManagedRelease $target $currentZip $current
    }

    $cachedItem = Find-PathItem $cachedZip
    if ($null -eq $cachedItem) {
        [IO.File]::Move($candidateZip, $cachedZip)
    } else {
        Assert-RegularItem $cachedItem $false
        if ((Get-FileHash -LiteralPath $cachedZip -Algorithm SHA256).Hash -ine $requested.Hash) {
            throw "Cached release '$cachedZip' failed SHA-256 validation."
        }
    }
    $newState = "$Version $($requested.Hash)" + [Environment]::NewLine
    if ($null -ne $current) { $newState += "$($current.Version) $($current.Hash)" + [Environment]::NewLine }
    [IO.File]::WriteAllText((Join-Path $transaction 'installed.txt'), $newState, $utf8)
    Switch-InstalledRelease $target $transaction $receiptPath ($null -ne $current)

    try {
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
