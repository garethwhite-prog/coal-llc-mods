<#
.SYNOPSIS
    Master 1-Command Test Runner for Coal LLC Modding Suite (Tiers 1, 2, and 3).
.EXAMPLE
    .\Run-AllTests.ps1
    .\Run-AllTests.ps1 -RebuildFirst
    .\Run-AllTests.ps1 -SkipGodotSmoke
#>
[CmdletBinding()]
param(
    [switch]$RebuildFirst,
    [switch]$SkipGodotSmoke
)

$ErrorActionPreference = "Stop"
$repoRoot = $PSScriptRoot

if ($RebuildFirst) {
    Write-Host "Rebuilding all Vortex-safe flat AIO archives first..." -ForegroundColor Yellow
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "Build-NexusFlatAIOs.ps1")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "tests\Test-ModSuite.ps1") -RepoRoot $repoRoot
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $SkipGodotSmoke) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "tests\Test-GodotBootSmoke.ps1")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host ""
Write-Host "ALL ENABLED TEST TIERS PASSED!" -ForegroundColor Green
exit 0
