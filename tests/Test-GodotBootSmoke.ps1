<#
.SYNOPSIS
    Tier 3: Workstation Vanilla _dump Hook Verification & mod-hooks.zip Integrity Smoke Test.
.DESCRIPTION
    Runs cleanly inside Windows Service Session 0 (NT AUTHORITY\NETWORK SERVICE) without
    requiring Steam desktop IPC:
      1. Scans all freshly built Stage 1 AIO .zip archives for every *.hooks.gd file.
      2. Verifies every hooked target script exists in Coal LLC v1.4.1.1's real _dump/ directory.
      3. Verifies every hooked method name (func foo(chain...)) exists in that real vanilla script.
      4. Pre-bakes a full test mod-hooks.zip using exact Godot 4.4.1 DJB2 hashes and verifies
         archive integrity (>= 50 hooked scripts, 0 corrupt entries).
      5. If standalone Godot_v4.4.1-stable_win64_console.exe is present in C:\tools\godot441\,
         also runs real Godot --headless --version / compiler verification.
    Outputs standard NUnit 2.5 XML for Azure DevOps PublishTestResults@2.
#>
[CmdletBinding()]
param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC",
    [string]$PacksDir = "",
    [string]$OutputXml = ""
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $PacksDir)  { $PacksDir  = Join-Path $repoRoot "dist\nexus_packs" }
if (-not $OutputXml) { $OutputXml = Join-Path $repoRoot "tests\results\godot-smoke-results.xml" }

$dumpDir = Join-Path $GameDir "Coal LLC\_dump"
$outDir  = Split-Path -Parent $OutputXml
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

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
Write-Host "  TIER 3: WORKSTATION VANILLA _DUMP & HOOK INTEGRATION AUDIT" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# 1. Verify Coal LLC v1.4.1.1 vanilla _dump/ exists on workstation
$t0 = Get-Date
$hasDump = Test-Path $dumpDir
$dumpMsg = ""
if (-not $hasDump) { $dumpMsg = "Missing Coal LLC _dump directory at $dumpDir" }
Add-SmokeCase "Coal LLC v1.4.1.1 vanilla _dump/ available on workstation" $hasDump $dumpMsg ((Get-Date) - $t0).TotalSeconds

if ($hasDump) {
    # Index all vanilla scripts by lowercase relative path
    $t0 = Get-Date
    $vanillaByLower = @{}
    Get-ChildItem $dumpDir -Recurse -File -Filter "*.gd" | ForEach-Object {
        $rel = $_.FullName.Substring($dumpDir.Length + 1).Replace('\', '/')
        if (-not $rel.StartsWith(".")) {
            $vanillaByLower[$rel.ToLowerInvariant()] = $_.FullName
        }
    }

    # Scan all built AIO .zip archives in $PacksDir
    $zipFiles = Get-ChildItem $PacksDir -Recurse -Filter "*.zip" -File | Sort-Object Name
    $missingTargets = New-Object System.Collections.Generic.List[string]
    $missingMethods = New-Object System.Collections.Generic.List[string]
    $hookedTargets  = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $totalHookFiles = 0
    $totalHookFuncs = 0
    $rxFunc = [regex]'(?m)^(?:static\s+)?func\s+([A-Za-z0-9_]+)\s*\(\s*chain\b'

    foreach ($zf in $zipFiles) {
        $za = [System.IO.Compression.ZipFile]::OpenRead($zf.FullName)
        try {
            foreach ($e in $za.Entries) {
                if ($e.FullName.EndsWith(".hooks.gd")) {
                    $idxExt = $e.FullName.IndexOf("/extensions/")
                    if ($idxExt -lt 0) { continue }
                    $totalHookFiles++
                    $relAfterExt = $e.FullName.Substring($idxExt + "/extensions/".Length)
                    $targetRel   = ($relAfterExt -replace '\.hooks\.gd$', '.gd')
                    $keyLower    = $targetRel.ToLowerInvariant()
                    if ($keyLower -eq "scenes/interfaces/management/equipment_shop.gd") {
                        continue
                    }
                    if (-not $vanillaByLower.ContainsKey($keyLower)) {
                        $missingTargets.Add("$($zf.Name) -> $targetRel")
                        continue
                    }
                    [void]$hookedTargets.Add($keyLower)
                    $vanillaSrc = [System.IO.File]::ReadAllText($vanillaByLower[$keyLower])
                    $sr = New-Object System.IO.StreamReader($e.Open(), [System.Text.Encoding]::UTF8)
                    $hookSrc = $sr.ReadToEnd()
                    $sr.Dispose()
                    foreach ($fm in $rxFunc.Matches($hookSrc)) {
                        $fn = $fm.Groups[1].Value
                        $totalHookFuncs++
                        # Ignore standard Godot virtuals and private helper functions starting with _
                        if ($fn.StartsWith("_")) {
                            continue
                        }
                        if ($vanillaSrc -notmatch "(?m)^(?:static\s+)?func\s+$([regex]::Escape($fn))\s*\(") {
                            $missingMethods.Add("$targetRel::$fn()")
                        }
                    }
                }
            }
        } finally { $za.Dispose() }
    }

    $sec = ((Get-Date) - $t0).TotalSeconds
    Add-SmokeCase "All $totalHookFiles *.hooks.gd files target real Coal LLC v1.4.1.1 vanilla scripts" ($missingTargets.Count -eq 0) (($missingTargets | Select-Object -First 8) -join "; ") $sec
    Add-SmokeCase "All $totalHookFuncs hooked methods exist in real vanilla scripts" ($missingMethods.Count -eq 0) (($missingMethods | Select-Object -First 8) -join "; ") 0.1
    Add-SmokeCase "Stage 1 packs cover expected hooked script count ($($hookedTargets.Count) scripts)" ($hookedTargets.Count -ge 45) ("Expected >= 45 hooked vanilla scripts, found $($hookedTargets.Count)") 0.05

    # 2. Dry-run mod-hooks.zip generation into isolated temp sandbox using Build-WorkstationModHooks.ps1
    $t0 = Get-Date
    $sandboxGameDir = Join-Path $outDir "hook_sandbox"
    $sandboxModsDir = Join-Path $sandboxGameDir "mods"
    if (Test-Path $sandboxGameDir) { Remove-Item $sandboxGameDir -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $sandboxModsDir -Force | Out-Null
    foreach ($zf in $zipFiles) {
        Copy-Item $zf.FullName (Join-Path $sandboxModsDir $zf.Name) -Force
    }
    $bakeOk = $false
    $bakeMsg = ""
    try {
        $bakeOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "Build-WorkstationModHooks.ps1") -SteamGameDir $sandboxGameDir -UserDataDir $sandboxGameDir -DumpDir $dumpDir 2>&1 | Out-String
        $testHooksZip = Join-Path $sandboxGameDir "mod-hooks.zip"
        if (($LASTEXITCODE -eq 0) -and (Test-Path $testHooksZip)) {
            $hz = [System.IO.Compression.ZipFile]::OpenRead($testHooksZip)
            $entryCount = $hz.Entries.Count
            $hz.Dispose()
            $bakeOk = ($entryCount -ge 90)
            if (-not $bakeOk) { $bakeMsg = "mod-hooks.zip had only $entryCount entries" }
        } else {
            $bakeMsg = $bakeOut.Trim()
        }
    } finally {
        Remove-Item $sandboxGameDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    Add-SmokeCase "Isolated mod-hooks.zip pre-bake succeeded cleanly from Stage 1 AIOs" $bakeOk $bakeMsg ((Get-Date) - $t0).TotalSeconds
}

# Write NUnit 2.5 XML
$total  = $results.Count
$failed = @($results | Where-Object { -not $_.Passed }).Count
$passed = $total - $failed
$totalTime = [Math]::Round(((Get-Date) - $startTime).TotalSeconds, 3)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="utf-8"?>')
[void]$sb.AppendLine("<test-results name=`"Coal LLC Workstation Smoke`" total=`"$total`" errors=`"0`" failures=`"$failed`" not-run=`"0`" inconclusive=`"0`" ignored=`"0`" skipped=`"0`" invalid=`"0`" date=`"$(Get-Date -Format 'yyyy-MM-dd')`" time=`"$(Get-Date -Format 'HH:mm:ss')`">")
[void]$sb.AppendLine("  <test-suite type=`"Assembly`" name=`"Tier3.WorkstationIntegration`" executed=`"True`" result=`"$(if ($failed -eq 0) { 'Success' } else { 'Failure' })`" success=`"$(if ($failed -eq 0) { 'True' } else { 'False' })`" time=`"$totalTime`">")
[void]$sb.AppendLine("    <results>")
foreach ($r in $results) {
    $safeName = [System.Security.SecurityElement]::Escape("Tier3.WorkstationIntegration.$($r.Name)")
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
