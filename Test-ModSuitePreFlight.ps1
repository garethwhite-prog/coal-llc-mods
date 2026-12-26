param(
    [string[]]$TargetMods = @()
)

$ErrorActionPreference = "Stop"
$repoRoot = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$steamRoot = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC"
$steamDump = Join-Path $steamRoot "_dump"
$failures = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

function Add-Issue([string]$modName, [string]$msg) {
    if ($TargetMods.Count -eq 0 -or ($TargetMods -contains $modName)) {
        $failures.Add("[$modName] $msg")
    } else {
        $warnings.Add("[$modName] $msg")
    }
}

function Test-ResPathExists([string]$resPath) {
    if ($resPath -notmatch '^res://(.+)$') { return $false }
    $rel = $Matches[1].Replace("/", "\")
    if ($rel -notlike "mods-unpacked\*" -and -not (Test-Path $steamDump)) { return $true }
    if (Test-Path (Join-Path $steamDump $rel)) { return $true }
    if ($rel -like "mods-unpacked\*") {
        $parts = $rel.Split("\")
        if ($parts.Length -ge 2) {
            $modDir = $parts[1]
            $candidate = Join-Path $repoRoot "mods-unpacked\$modDir\$rel"
            if (Test-Path $candidate) { return $true }
        }
    }
    return $false
}

if (Test-Path (Join-Path $steamRoot "override.cfg")) {
    $failures.Add("[SteamRoot] Unstable override.cfg detected in $steamRoot")
}

$modDirs = Get-ChildItem -Path (Join-Path $repoRoot "mods-unpacked") -Directory
foreach ($dir in $modDirs) {
    $modName = $dir.Name
    if ($TargetMods.Count -gt 0 -and -not ($TargetMods -contains $modName)) {
        continue
    }

    $manifests = Get-ChildItem -Path $dir.FullName -Recurse -Filter "manifest.json"
    if ($manifests.Count -eq 0) {
        Add-Issue $modName "No manifest.json found."
    }
    foreach ($mf in $manifests) {
        try {
            $null = (Get-Content -Path $mf.FullName -Raw) | ConvertFrom-Json
        } catch {
            Add-Issue $modName "Invalid JSON in $($mf.FullName): $($_.Exception.Message)"
        }
    }

    $gdFiles = Get-ChildItem -Path $dir.FullName -Recurse -Filter "*.gd"
    foreach ($gd in $gdFiles) {
        $rel = $gd.FullName.Substring($repoRoot.Length + 1)
        $bytes = [System.IO.File]::ReadAllBytes($gd.FullName)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            Add-Issue $modName "UTF-8 BOM detected in $rel (must be UTF-8 without BOM)."
        }

        $untypedVars = @{}
        $lines = Get-Content -Path $gd.FullName
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            $lineNum = $i + 1

            if ($line -match '^(\t+ +| +\t+)') {
                Add-Issue $modName "Mixed tabs/spaces indentation at ${rel}:${lineNum}"
            }

            if ($line -match '"[^"]*%[^"]*"\s*%') {
                if ($line -match '"[^"]*%[\+\-\#0-9\.\*]*[eEgGpnaA][^"]*"\s*%') {
                    Add-Issue $modName "Unsupported Godot 4 format specifier (%e/%g/%p/%a) at ${rel}:${lineNum}"
                }
            }

            if ($line -match '\$\{T\}|\$\{Q\}') {
                Add-Issue $modName "Unexpanded template token at ${rel}:${lineNum}"
            }

            if ($line -match 'preload\(\s*"(res://[^"]+)"\s*\)') {
                $pRes = $Matches[1]
                if (-not (Test-ResPathExists $pRes)) {
                    Add-Issue $modName "Missing preload target '$pRes' at ${rel}:${lineNum}"
                }
            }

            if ($line -match '^\s*var\s+([A-Za-z0-9_]+)\s*=') {
                $untypedVars[$Matches[1]] = $true
            }
            if ($line -match '^\s*var\s+([A-Za-z0-9_]+)\s*:=\s*([A-Za-z0-9_]+)\.') {
                $lhs = $Matches[1]
                $recv = $Matches[2]
                if ($untypedVars.ContainsKey($recv)) {
                    Add-Issue $modName "Unsafe ':=' type inference on untyped variable '$recv' for '$lhs' at ${rel}:${lineNum}"
                }
            }

            if ($line -match '^func\s+[A-Za-z0-9_]+\s*\(.*\)\s*(->\s*[^:]+)?\s*:\s*$') {
                $foundBody = $false
                for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                    $next = $lines[$j]
                    if ($next -match '^\s*$' -or $next -match '^\s*#') {
                        continue
                    }
                    if ($next -match '^[\t ]+\S') {
                        $foundBody = $true
                    }
                    break
                }
                if (-not $foundBody) {
                    Add-Issue $modName "Expected indented block after function declaration at ${rel}:${lineNum}"
                }
            }
        }
    }
}

Write-Output "Pre-Flight Check Complete | Failures: $($failures.Count) | Warnings: $($warnings.Count)"
foreach ($w in $warnings) { Write-Output "WARN: $w" }
foreach ($f in $failures) { Write-Output "FAIL: $f" }

if ($failures.Count -gt 0) {
    exit 1
}
exit 0
