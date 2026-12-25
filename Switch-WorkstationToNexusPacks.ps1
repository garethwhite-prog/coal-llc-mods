param(
    [ValidateSet("InstallNexusAIO", "CleanForVortex", "RestoreDevZips")]
    [string]$Mode = "InstallNexusAIO",
    [switch]$KeepThirdPartyZips = $true
)

$ErrorActionPreference = "Stop"
$steamGame   = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC"
$modsDir     = Join-Path $steamGame "mods"
$unpackedDir = Join-Path $steamGame "mods-unpacked"
$hooksZip    = Join-Path $steamGame "mod-hooks.zip"
$backupDir   = Join-Path $steamGame "mods_dev_backup"
$packsRoot   = "C:\Dev\coal-llc-mods\dist\nexus_packs"

$running = Get-Process | Where-Object { $_.ProcessName -match '^Coal' }
if ($running) {
    throw "Coal LLC is currently running (PID $($running.Id)). Please close Coal LLC before switching mod packs!"
}
if (Test-Path $modsDir) {
    $probeZip = Get-ChildItem $modsDir -Filter "*.zip" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($probeZip) {
        try {
            $testStream = [System.IO.File]::Open($probeZip.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
            $testStream.Dispose()
        } catch {
            throw "Coal LLC is currently open and locking $($probeZip.Name). Please close Coal LLC first, then re-run Switch-WorkstationToNexusPacks.ps1!"
        }
    }
}

function Clear-HookCache {
    if (Test-Path $hooksZip) {
        Remove-Item $hooksZip -Force
        Write-Host "Cleared stale mod-hooks.zip (will regenerate cleanly on next launch)."
    }
    $mlCache = "C:\Users\garet\AppData\Roaming\Godot\app_userdata\Coal LLC\mod_loader_cache.json"
    if (Test-Path $mlCache) {
        Remove-Item $mlCache -Force
        Write-Host "Cleared stale mod_loader_cache.json."
    }
}

function Backup-And-Clean-GarethZips {
    if (-not (Test-Path $modsDir)) { New-Item -ItemType Directory -Path $modsDir -Force | Out-Null }
    $garethZips = Get-ChildItem $modsDir -Filter "*.zip" -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match '^(gareth-|0[1-9]_|Coal_LLC_2_0)'
    }
    if ($garethZips.Count -gt 0 -and -not (Test-Path $backupDir)) {
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        Copy-Item (Join-Path $modsDir "*.zip") $backupDir -Force
        Write-Host "Backed up $((Get-ChildItem $backupDir -Filter '*.zip').Count) zips -> $backupDir"
    }
    foreach ($z in $garethZips) { Remove-Item $z.FullName -Force }
    if (-not $KeepThirdPartyZips) {
        Get-ChildItem $modsDir -Filter "*.zip" | Remove-Item -Force
    }
    if (Test-Path $unpackedDir) {
        Remove-Item $unpackedDir -Recurse -Force
    }
}

if ($Mode -eq "RestoreDevZips") {
    if (-not (Test-Path $backupDir)) { throw "No backup found at $backupDir" }
    Backup-And-Clean-GarethZips
    Copy-Item (Join-Path $backupDir "*.zip") $modsDir -Force
    Clear-HookCache
    Write-Host "Restored $((Get-ChildItem $modsDir -Filter '*.zip').Count) dev zips from $backupDir."
    exit 0
}

if ($Mode -eq "CleanForVortex") {
    Backup-And-Clean-GarethZips
    Clear-HookCache
    Write-Host "Cleaned Gareth mods from Coal LLC\mods\. Ready for Vortex 1-click installs!"
    exit 0
}

# Mode: InstallNexusAIO — drops all 9 flat single-archive Nexus ModLoader .zip packs directly into Coal LLC\mods\
Backup-And-Clean-GarethZips

$flatNexusPacks = @(
    "01_Core_Framework_And_Save_Suite\01_Core_Framework_And_Save_Suite_AIO.zip",
    "02_Beyond_Onyx_And_Endgame_Arsenal\02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip",
    "03_Heavy_Ordnance_Tanks_And_Airstrikes\03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip",
    "04_Custom_Classes_And_Professions\04_Custom_Classes_And_Professions_AIO.zip",
    "05_Custom_Maps_Biomes_And_Hazards\05_Custom_Maps_Biomes_And_Hazards_AIO.zip",
    "06_Workforce_Drones_And_Automation\06_Workforce_Drones_And_Automation_AIO.zip",
    "07_Mining_QoL_Logistics_And_Performance\07_Mining_QoL_Logistics_And_Performance_AIO.zip",
    "08_Universal_Multi_Language_Pack\08_Universal_Multi_Language_Pack_v1.0.0.zip",
    "09_Coal_LLC_2_0\Coal_LLC_2_0_AIO.zip"
)

$deployed = 0
foreach ($relZip in $flatNexusPacks) {
    $fullZip = Join-Path $packsRoot $relZip
    if (-not (Test-Path $fullZip)) { Write-Warning "Missing: $fullZip"; continue }
    $leaf = Split-Path $fullZip -Leaf
    Copy-Item $fullZip (Join-Path $modsDir $leaf) -Force
    $deployed++
    Write-Host "Deployed flat ModLoader AIO -> Coal LLC\mods\$leaf"
}

Clear-HookCache
$hookBuilder = "C:\Dev\coal-llc-mods\Build-WorkstationModHooks.ps1"
if (Test-Path $hookBuilder) {
    powershell -ExecutionPolicy Bypass -File $hookBuilder -SteamGameDir $steamGame
}
$tCount = (Get-ChildItem $modsDir -Filter "*.zip").Count
Write-Host "`nSUCCESS! $deployed flat Nexus AIO zips + $($tCount - $deployed) third-party zips = $tCount total ModLoader archives ready in Coal LLC\mods\!"
