#Requires -Version 5.1

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$BaseCommit,

    [string]$HeadCommit = 'HEAD'
)

$ErrorActionPreference = 'Stop'

$root = git rev-parse --show-toplevel
if ($LASTEXITCODE -ne 0) {
    throw 'Run this validator inside a Git working tree.'
}

git -C $root diff --check "${BaseCommit}...${HeadCommit}" --
if ($LASTEXITCODE -ne 0) {
    throw 'Git diff check failed. Verify whitespace and the availability of both commits and their merge base.'
}

# Use a text allowlist so images, archives and other binary formats stay out.
$powerShellExtensions = @('.ps1', '.psm1', '.psd1')
$textExtensions = $powerShellExtensions + @('.md', '.txt', '.yml', '.yaml', '.json', '.xml', '.csv', '.tsv', '.toml', '.ini', '.sh')
$textNames = @('.editorconfig', '.gitattributes', '.gitignore', 'LICENSE', 'README')
$utf8 = [System.Text.UTF8Encoding]::new($false, $true)

# Git emits raw UTF-8 paths with -z. Keep spaces in paths and skip symlinks and gitlinks by mode.
$previousEncoding = [Console]::OutputEncoding
try {
    [Console]::OutputEncoding = $utf8
    $entries = (git -C $root ls-files --stage -z) -join "`n"
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not list tracked files.'
    }
} finally {
    [Console]::OutputEncoding = $previousEncoding
}

$textCount = 0
$scriptCount = 0
$problems = foreach ($entry in ($entries -split "`0")) {
    if ($entry -notmatch '^100(644|755) [0-9a-f]+ 0\t') {
        continue
    }

    $path = $entry.Substring($Matches[0].Length)
    $extension = [System.IO.Path]::GetExtension($path)
    $name = [System.IO.Path]::GetFileName($path)
    if ($extension -notin $textExtensions -and $name -notin $textNames) {
        continue
    }

    $textCount++
    $bytes = [System.IO.File]::ReadAllBytes((Join-Path $root $path))
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        "${path}: UTF-8 BOM is not allowed."
        continue
    }

    try {
        $content = $utf8.GetString($bytes)
    } catch [System.Text.DecoderFallbackException] {
        "${path}: invalid UTF-8."
        continue
    }

    if ($extension -in $powerShellExtensions) {
        $scriptCount++
        $tokens = $null
        $parseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseInput($content, $path, [ref]$tokens, [ref]$parseErrors)
        foreach ($parseError in $parseErrors) {
            "${path}:$($parseError.Extent.StartLineNumber):$($parseError.Extent.StartColumnNumber): $($parseError.Message)"
        }
    }
}

if ($problems) {
    throw ($problems -join [Environment]::NewLine)
}

Write-Output "Validated whitespace, encoding for $textCount tracked text file(s), and syntax for $scriptCount PowerShell file(s)."
