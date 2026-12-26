<#
.SYNOPSIS
    Tier 3: Real Godot 4.4.1 Headless Boot & Log Audit Smoke Test.
.DESCRIPTION
    Launches the real Coal LLC.exe in --headless mode with SteamAppId=3361510
    and --log-file pointing into tests/results/ so Godot 4.4.1's actual GDScript
    compiler and ModLoader 7.0.1 compile and initialize every deployed mod.
    Audits the resulting Godot log for zero Compile Errors, Parse Errors,
    Failed Script Loads, or Runtime SCRIPT ERRORs, and writes NUnit 2.5 XML.
#>
[CmdletBinding()]
param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC",
    [string]$UserDataDir = "",
    [string]$OutputXml = "",
    [int]$TimeoutSeconds = 25
)

$ErrorActionPreference = "Stop"
if (-not $UserDataDir) { $UserDataDir = Join-Path $env:APPDATA "Godot\app_userdata\Coal LLC" }
if (-not $OutputXml) { $OutputXml = Join-Path (Split-Path -Parent $PSScriptRoot) "tests\results\godot-smoke-results.xml" }

$exePath = Join-Path $GameDir "Coal LLC\Coal LLC.exe"
if (-not (Test-Path $exePath)) { $exePath = Join-Path $GameDir "Coal LLC.exe" }
$exeDir  = Split-Path -Parent $exePath

$outDir   = Split-Path -Parent $OutputXml
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$smokeLog = Join-Path $outDir "smoke_godot.log"
$stdOut   = Join-Path $outDir "smoke_stdout.log"
$stdErr   = Join-Path $outDir "smoke_stderr.log"

$results = New-Object System.Collections.Generic.List[object]
$startTime = Get-Date

function Add-SmokeCase([string]$Name, [bool]$Passed, [string]$Message = "", [double]$Sec = 0.0) {
    $results.Add([pscustomobject]@{
        Name        = $Name
        Passed      = $Passed
        Message     = $Message
        DurationSec = [Math]::Round($Sec, 3)
    })
    if ($Passed) {
        Write-Host ("  [PASS] {0}" -f $Name) -ForegroundColor Green
    } else {
        Write-Host ("  [FAIL] {0} -> {1}" -f $Name, $Message) -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  TIER 3: REAL GODOT 4.4.1 HEADLESS BOOT SMOKE TEST" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# Safety guard: NEVER kill or interfere with an active interactive Coal LLC game session
$existing = Get-Process -Name "Coal LLC*" -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host "  [SKIP] Coal LLC.exe is currently running interactively. Close the game to run Tier 3 smoke test." -ForegroundColor Yellow
    exit 0
}

if (-not (Test-Path $exePath)) {
    Write-Host "  [SKIP] Coal LLC.exe not found at $exePath (expected on cloud-only CI agents)." -ForegroundColor Yellow
    exit 0
}

Remove-Item $smokeLog,$stdOut,$stdErr -Force -ErrorAction SilentlyContinue

$t0 = Get-Date
$prevSteamId = $env:SteamAppId
$env:SteamAppId = "3361510"
Write-Host "  Launching headless Godot 4.4.1 from $exeDir..." -ForegroundColor DarkGray
try {
    $proc = Start-Process -FilePath $exePath `
        -ArgumentList "--headless","--quit-after","180","--log-file",$smokeLog `
        -WorkingDirectory $exeDir `
        -RedirectStandardOutput $stdOut `
        -RedirectStandardError $stdErr `
        -PassThru
    $exited = $proc.WaitForExit($TimeoutSeconds * 1000)
    if (-not $exited) {
        try { $proc.Kill() } catch { }
        Start-Sleep -Milliseconds 500
    }
} finally {
    $env:SteamAppId = $prevSteamId
}
$bootSec = ((Get-Date) - $t0).TotalSeconds

# Combine Godot's --log-file + stdout/stderr (fallback to %APPDATA% godot.log if needed)
$allLines = New-Object System.Collections.Generic.List[string]
foreach ($lf in @($smokeLog, $stdOut, $stdErr)) {
    if (Test-Path $lf) {
        foreach ($ln in (Get-Content $lf -ErrorAction SilentlyContinue)) {
            $allLines.Add([string]$ln)
        }
    }
}
if ($allLines.Count -eq 0) {
    $fallbackLog = Join-Path $UserDataDir "logs\godot.log"
    if (Test-Path $fallbackLog) {
        foreach ($ln in (Get-Content $fallbackLog -ErrorAction SilentlyContinue)) {
            $allLines.Add([string]$ln)
        }
    }
}

$hasOutput = ($allLines.Count -gt 0)
$bootMsg = ""
if (-not $hasOutput) { $bootMsg = "Godot produced 0 log lines (exe=$exePath, wd=$exeDir)" }
Add-SmokeCase "Godot 4.4.1 headless launch produced boot log ($($allLines.Count) lines)" $hasOutput $bootMsg $bootSec

if ($hasOutput) {
    $compileErrs = @($allLines | Select-String -Pattern 'Compile Error|Parse Error|Failed to load script' | ForEach-Object { $_.Line.Trim() })
    Add-SmokeCase "Zero GDScript Compile/Parse Errors across all loaded mods" ($compileErrs.Count -eq 0) (($compileErrs | Select-Object -First 8) -join " | ") 0.1

    $runtimeErrs = @($allLines | Select-String -Pattern 'SCRIPT ERROR:' | Where-Object { $_.Line -notmatch 'Compile Error|Parse Error' } | ForEach-Object { $_.Line.Trim() })
    Add-SmokeCase "Zero runtime SCRIPT ERRORs during boot" ($runtimeErrs.Count -eq 0) (($runtimeErrs | Select-Object -First 8) -join " | ") 0.1
}

# Write NUnit 2.5 XML
$total  = $results.Count
$failed = @($results | Where-Object { -not $_.Passed }).Count
$passed = $total - $failed
$totalTime = [Math]::Round(((Get-Date) - $startTime).TotalSeconds, 3)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="utf-8"?>')
[void]$sb.AppendLine("<test-results name=`"Coal LLC Godot Smoke`" total=`"$total`" errors=`"0`" failures=`"$failed`" not-run=`"0`" inconclusive=`"0`" ignored=`"0`" skipped=`"0`" invalid=`"0`" date=`"$(Get-Date -Format 'yyyy-MM-dd')`" time=`"$(Get-Date -Format 'HH:mm:ss')`">")
[void]$sb.AppendLine("  <test-suite type=`"Assembly`" name=`"Tier3.GodotSmoke`" executed=`"True`" result=`"$(if ($failed -eq 0) { 'Success' } else { 'Failure' })`" success=`"$(if ($failed -eq 0) { 'True' } else { 'False' })`" time=`"$totalTime`">")
[void]$sb.AppendLine("    <results>")
foreach ($r in $results) {
    $safeName = [System.Security.SecurityElement]::Escape("Tier3.GodotSmoke.$($r.Name)")
    if ($r.Passed) {
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"Success`" success=`"True`" time=`"$($r.DurationSec)`" />")
    } else {
        $safeMsg = [System.Security.SecurityElement]::Escape($r.Message)
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"Failure`" success=`"False`" time=`"$($r.DurationSec)`">")
        [void]$sb.AppendLine("        <failure><message>$safeMsg</message></failure>")
        [void]$sb.AppendLine("      </test-case>")
    }
}
[void]$sb.AppendLine("    </results>")
[void]$sb.AppendLine("  </test-suite>")
[void]$sb.AppendLine("</test-results>")
[System.IO.File]::WriteAllText($OutputXml, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "  TIER 3 SUMMARY: $passed / $total PASSED | $failed FAILED ($totalTime s)" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
if ($failed -gt 0) { exit 1 } else { exit 0 }
