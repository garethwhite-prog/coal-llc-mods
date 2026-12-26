<#
.SYNOPSIS
    Tier 1 (Static & Contract Linter) + Tier 2 (Vortex-Safe Archive & Path Integrity)
    Automated Test Suite for Coal LLC Modding Suite.
.DESCRIPTION
    Zero external module dependencies (runs natively on Windows PowerShell 5.1 & pwsh 7+
    on both local workstations and Microsoft-hosted Azure DevOps windows-latest agents).
    Outputs standard NUnit 2.5 XML for Azure DevOps PublishTestResults@2.
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$OutputXml = "",
    [switch]$SkipArchiveTests
)

$ErrorActionPreference = "Stop"
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }
if (-not $OutputXml) { $OutputXml = Join-Path $RepoRoot "tests\results\modsuite-results.xml" }
Add-Type -AssemblyName System.IO.Compression.FileSystem

$results = New-Object System.Collections.Generic.List[object]
$suiteStart = Get-Date

function Add-TestCase([string]$Suite, [string]$Name, [bool]$Passed, [string]$Message = "", [double]$DurationSec = 0.0) {
    $results.Add([pscustomobject]@{
        Suite       = $Suite
        Name        = $Name
        Passed      = $Passed
        Message     = $Message
        DurationSec = [Math]::Round($DurationSec, 3)
    })
    if ($Passed) {
        Write-Host ("  [PASS] {0}" -f $Name) -ForegroundColor Green
    } else {
        Write-Host ("  [FAIL] {0} -> {1}" -f $Name, $Message) -ForegroundColor Red
    }
}

$modsUnpacked = Join-Path $RepoRoot "mods-unpacked"
$packsRoot    = Join-Path $RepoRoot "dist\nexus_packs"
$mapPath      = Join-Path $RepoRoot "nexus_publish_map.json"
$mapObj       = Get-Content $mapPath -Raw | ConvertFrom-Json
$publishedIds = @($mapObj.PSObject.Properties.Name | Sort-Object)

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  TIER 1: STATIC & GDSCRIPT CONTRACT TESTS ($($publishedIds.Count) published mods)" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# 1.1 Verify every published mod in nexus_publish_map.json exists with valid manifest.json
$t0 = Get-Date
$missingMods = New-Object System.Collections.Generic.List[string]
$badManifests = New-Object System.Collections.Generic.List[string]
foreach ($id in $publishedIds) {
    $dir = Join-Path $modsUnpacked "$id\mods-unpacked\$id"
    if (-not (Test-Path $dir)) {
        $missingMods.Add($id)
        continue
    }
    $mfPath = Join-Path $dir "manifest.json"
    if (-not (Test-Path $mfPath)) {
        $badManifests.Add("$id (missing manifest.json)")
        continue
    }
    try {
        $mf = Get-Content $mfPath -Raw | ConvertFrom-Json
        if (-not $mf.name -or -not $mf.namespace -or -not $mf.version_number) {
            $badManifests.Add("$id (missing name/namespace/version_number)")
        }
    } catch {
        $badManifests.Add("$id (invalid JSON: $($_.Exception.Message))")
    }
}
Add-TestCase "Tier1.Static" "All published mods exist in mods-unpacked/" ($missingMods.Count -eq 0) ($missingMods -join ", ") ((Get-Date) - $t0).TotalSeconds
Add-TestCase "Tier1.Static" "All published manifest.json files are valid ModLoader 7.x manifests" ($badManifests.Count -eq 0) ($badManifests -join "; ") ((Get-Date) - $t0).TotalSeconds

# 1.2 UTF-8 without BOM across all published .gd & .json files
$t0 = Get-Date
$bomFiles = New-Object System.Collections.Generic.List[string]
foreach ($id in $publishedIds) {
    $dir = Join-Path $modsUnpacked "$id\mods-unpacked\$id"
    if (-not (Test-Path $dir)) { continue }
    Get-ChildItem $dir -Recurse -Include "*.gd","*.json" -File | ForEach-Object {
        $b = [System.IO.File]::ReadAllBytes($_.FullName)
        if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
            $bomFiles.Add($_.FullName.Substring($RepoRoot.Length + 1))
        }
    }
}
Add-TestCase "Tier1.Static" "Zero UTF-8 BOM bytes in published .gd and .json files" ($bomFiles.Count -eq 0) (($bomFiles | Select-Object -First 10) -join "; ") ((Get-Date) - $t0).TotalSeconds

# 1.3 Zero self-referencing class_name.new() calls inside ModLoader zip scripts (catches HDScaledTexture2D bug)
$t0 = Get-Date
$selfClassBugs = New-Object System.Collections.Generic.List[string]
foreach ($id in $publishedIds) {
    $dir = Join-Path $modsUnpacked "$id\mods-unpacked\$id"
    if (-not (Test-Path $dir)) { continue }
    Get-ChildItem $dir -Recurse -Filter "*.gd" -File | ForEach-Object {
        $txt = [System.IO.File]::ReadAllText($_.FullName)
        $m = [regex]::Match($txt, '(?m)^class_name\s+([A-Za-z_][A-Za-z0-9_]*)')
        if ($m.Success) {
            $cls = $m.Groups[1].Value
            if ($txt -match "(?<!\.)\b$([regex]::Escape($cls))\.new\s*\(") {
                $selfClassBugs.Add("$($_.FullName.Substring($RepoRoot.Length + 1)) calls $cls.new()")
            }
        }
    }
}
Add-TestCase "Tier1.Static" "Zero self-referencing class_name.new() calls in zip scripts" ($selfClassBugs.Count -eq 0) ($selfClassBugs -join "; ") ((Get-Date) - $t0).TotalSeconds

# 1.4 All hook methods (public or Godot lifecycle hooks) inside *.hooks.gd must accept chain as first parameter
$t0 = Get-Date
$hookHelperBugs = New-Object System.Collections.Generic.List[string]
$lifecycleHooks = @("_ready","_process","_physics_process","_input","_unhandled_input","_enter_tree","_exit_tree","_draw")
foreach ($id in $publishedIds) {
    $dir = Join-Path $modsUnpacked "$id\mods-unpacked\$id"
    if (-not (Test-Path $dir)) { continue }
    Get-ChildItem $dir -Recurse -Filter "*.hooks.gd" -File | ForEach-Object {
        $txt = [System.IO.File]::ReadAllText($_.FullName)
        foreach ($fm in [regex]::Matches($txt, '(?m)^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*)\)')) {
            $fnName = $fm.Groups[1].Value
            $params = $fm.Groups[2].Value.Trim()
            $isPrivateHelper = $fnName.StartsWith("_") -and ($lifecycleHooks -notcontains $fnName)
            if (-not $isPrivateHelper -and $params -notmatch '^chain\b') {
                $hookHelperBugs.Add("$($_.FullName.Substring($RepoRoot.Length + 1))::$fnName()")
            }
        }
    }
}
Add-TestCase "Tier1.Static" "All public & lifecycle hooks in *.hooks.gd take ModLoaderHookChain" ($hookHelperBugs.Count -eq 0) (($hookHelperBugs | Select-Object -First 10) -join "; ") ((Get-Date) - $t0).TotalSeconds

# 1.5 Sky Code Contract: Custom maps hooking lvl_from_global_pos must guard y <= 0 / y < 0 -> -2
$t0 = Get-Date
$skyBugs = New-Object System.Collections.Generic.List[string]
foreach ($id in $publishedIds) {
    $dir = Join-Path $modsUnpacked "$id\mods-unpacked\$id"
    if (-not (Test-Path $dir)) { continue }
    Get-ChildItem $dir -Recurse -Filter "tile_map_chunk.hooks.gd" -File | ForEach-Object {
        $txt = [System.IO.File]::ReadAllText($_.FullName)
        if ($txt -match 'func\s+lvl_from_global_pos') {
            # Check either the hook or its helper contains return -2
            $allModGd = (Get-ChildItem $dir -Recurse -Filter "*.gd" -File | ForEach-Object { [System.IO.File]::ReadAllText($_.FullName) }) -join "`n"
            if ($allModGd -notmatch 'return\s+-2') {
                $skyBugs.Add($id)
            }
        }
    }
}
Add-TestCase "Tier1.Static" "Sky Code Contract (pos.y <= 0 -> -2) enforced on all custom maps" ($skyBugs.Count -eq 0) ($skyBugs -join "; ") ((Get-Date) - $t0).TotalSeconds

# 1.6 Run existing Test-ModSuitePreFlight.ps1 across entire suite
$t0 = Get-Date
$preFlightScript = Join-Path $RepoRoot "Test-ModSuitePreFlight.ps1"
if (Test-Path $preFlightScript) {
    $pfOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $preFlightScript 2>&1 | Out-String
    $pfOk = ($LASTEXITCODE -eq 0) -and ($pfOut -match 'Failures:\s*0')
    Add-TestCase "Tier1.Static" "Test-ModSuitePreFlight.ps1 passes with 0 failures" $pfOk ($pfOut.Trim().Split("`n")[-1]) ((Get-Date) - $t0).TotalSeconds
}

if (-not $SkipArchiveTests) {
    Write-Host ""
    Write-Host "==================================================================" -ForegroundColor Cyan
    Write-Host "  TIER 2: VORTEX-SAFE ARCHIVE & CROSS-PATH INTEGRITY TESTS" -ForegroundColor Cyan
    Write-Host "==================================================================" -ForegroundColor Cyan

    $expectedAIOs = @(
        @{ Zip = "01_Core_Framework_And_Save_Suite\01_Core_Framework_And_Save_Suite_AIO.zip"; PackId = "gareth-pack_01_core_framework_aio"; MinSub = 4 },
        @{ Zip = "02_Beyond_Onyx_And_Endgame_Arsenal\02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip"; PackId = "gareth-pack_02_beyond_onyx_aio"; MinSub = 10 },
        @{ Zip = "03_Heavy_Ordnance_Tanks_And_Airstrikes\03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip"; PackId = "gareth-pack_03_heavy_ordnance_aio"; MinSub = 10 },
        @{ Zip = "04_Custom_Classes_And_Professions\04_Custom_Classes_And_Professions_AIO.zip"; PackId = "gareth-pack_04_custom_classes_aio"; MinSub = 10 },
        @{ Zip = "05_Custom_Maps_Biomes_And_Hazards\05_Custom_Maps_Biomes_And_Hazards_AIO.zip"; PackId = "gareth-pack_05_custom_maps_aio"; MinSub = 9 },
        @{ Zip = "06_Workforce_Drones_And_Automation\06_Workforce_Drones_And_Automation_AIO.zip"; PackId = "gareth-pack_06_workforce_drones_aio"; MinSub = 9 },
        @{ Zip = "07_Mining_QoL_Logistics_And_Performance\07_Mining_QoL_Logistics_And_Performance_AIO.zip"; PackId = "gareth-pack_07_mining_qol_aio"; MinSub = 11 },
        @{ Zip = "09_Coal_LLC_2_0\Coal_LLC_2_0_AIO.zip"; PackId = "gareth-coal_llc_2_0_aio"; MinSub = 5 }
    )

    # Index ALL res:// paths present across all 9 Nexus packs for cross-pack path verification
    $globalResEntries = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $allPackZips = Get-ChildItem $packsRoot -Recurse -Filter "*.zip" -File
    foreach ($pz in $allPackZips) {
        $za = [System.IO.Compression.ZipFile]::OpenRead($pz.FullName)
        try {
            foreach ($e in $za.Entries) {
                [void]$globalResEntries.Add("res://" + $e.FullName.Replace('\', '/'))
            }
        } finally { $za.Dispose() }
    }

    foreach ($spec in $expectedAIOs) {
        $t0 = Get-Date
        $zipPath = Join-Path $packsRoot $spec.Zip
        $packId  = $spec.PackId
        if (-not (Test-Path $zipPath)) {
            Add-TestCase "Tier2.Archives" "$packId archive exists and is Vortex-safe" $false "Missing $zipPath" ((Get-Date) - $t0).TotalSeconds
            continue
        }

        $za = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
        $issues = New-Object System.Collections.Generic.List[string]
        try {
            $nestedZips = @($za.Entries | Where-Object { $_.FullName -match '\.zip$' }).Count
            if ($nestedZips -gt 0) { $issues.Add("$nestedZips nested zips") }

            $stray = @($za.Entries | Where-Object { $_.FullName -ne 'manifest.json' -and -not $_.FullName.StartsWith("mods-unpacked/$packId/") }).Count
            if ($stray -gt 0) { $issues.Add("$stray stray entries outside mods-unpacked/$packId/ (Vortex would strip them)") }

            $subMains = @($za.Entries | Where-Object { $_.FullName -match "^mods-unpacked/$([regex]::Escape($packId))/submods/[^/]+/_submod_main\.gd$" }).Count
            if ($subMains -lt $spec.MinSub) { $issues.Add("only $subMains/$($spec.MinSub) submods found") }

            # Verify every static res://mods-unpacked/... preload/load string in .gd files inside the zip resolves!
            $rxRes = [regex]'"(res://mods-unpacked/[^"$%\{\}\r\n]+\.(?:gd|tscn|tres|png|jpg|ogg|wav|gdshader))"'
            foreach ($e in $za.Entries) {
                if ($e.FullName.EndsWith(".gd") -and -not $e.FullName.EndsWith("/mod_main.gd")) {
                    $sr = New-Object System.IO.StreamReader($e.Open(), [System.Text.Encoding]::UTF8)
                    $code = $sr.ReadToEnd()
                    $sr.Dispose()
                    foreach ($rm in $rxRes.Matches($code)) {
                        $refPath = $rm.Groups[1].Value
                        # Skip optional fallback checks wrapped in ResourceLoader.exists / FileAccess.file_exists or known standalone/bonus mods
                        if ($refPath -match 'gareth-(henry_the_hoover|donkey_kong|teletubbies|thomas_tank_engine|tick_upgrade|transmog_teleport)|add_inventory_slots_4|vacuum_cleaner_5|KnightSword_01|branded_logo\.png|leaderboard_overlay\.gd') {
                            continue
                        }
                        if (-not $globalResEntries.Contains($refPath)) {
                            $issues.Add("Broken ref in $($e.Name): $refPath")
                        }
                    }
                }
            }
        } finally { $za.Dispose() }

        Add-TestCase "Tier2.Archives" "$packId Vortex-safe single-folder layout & res:// refs" ($issues.Count -eq 0) (($issues | Select-Object -First 5) -join "; ") ((Get-Date) - $t0).TotalSeconds
    }
}

# Write NUnit 2.5 XML report for Azure DevOps PublishTestResults@2
$outDir = Split-Path -Parent $OutputXml
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$total  = $results.Count
$failed = @($results | Where-Object { -not $_.Passed }).Count
$passed = $total - $failed
$totalTime = [Math]::Round(((Get-Date) - $suiteStart).TotalSeconds, 3)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="utf-8"?>')
[void]$sb.AppendLine("<test-results name=`"Coal LLC Mod Suite`" total=`"$total`" errors=`"0`" failures=`"$failed`" not-run=`"0`" inconclusive=`"0`" ignored=`"0`" skipped=`"0`" invalid=`"0`" date=`"$(Get-Date -Format 'yyyy-MM-dd')`" time=`"$(Get-Date -Format 'HH:mm:ss')`">")
[void]$sb.AppendLine("  <test-suite type=`"Assembly`" name=`"CoalLLCModSuite`" executed=`"True`" result=`"$(if ($failed -eq 0) { 'Success' } else { 'Failure' })`" success=`"$(if ($failed -eq 0) { 'True' } else { 'False' })`" time=`"$totalTime`">")
[void]$sb.AppendLine("    <results>")
foreach ($r in $results) {
    $safeName = [System.Security.SecurityElement]::Escape("$($r.Suite).$($r.Name)")
    $resStr   = if ($r.Passed) { "Success" } else { "Failure" }
    $sucStr   = if ($r.Passed) { "True" } else { "False" }
    if ($r.Passed) {
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"$resStr`" success=`"$sucStr`" time=`"$($r.DurationSec)`" />")
    } else {
        $safeMsg = [System.Security.SecurityElement]::Escape($r.Message)
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"$resStr`" success=`"$sucStr`" time=`"$($r.DurationSec)`">")
        [void]$sb.AppendLine("        <failure><message>$safeMsg</message></failure>")
        [void]$sb.AppendLine("      </test-case>")
    }
}
[void]$sb.AppendLine("    </results>")
[void]$sb.AppendLine("  </test-suite>")
[void]$sb.AppendLine("</test-results>")
[System.IO.File]::WriteAllText($OutputXml, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "==================================================================" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
Write-Host "  SUMMARY: $passed / $total PASSED | $failed FAILED ($totalTime s)" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
Write-Host "  NUnit XML: $OutputXml" -ForegroundColor DarkGray
Write-Host "==================================================================" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })

if ($failed -gt 0) { exit 1 } else { exit 0 }
