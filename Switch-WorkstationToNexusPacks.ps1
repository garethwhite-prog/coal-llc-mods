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

# Guard against running while Coal LLC is open
$running = Get-Process | Where-Object { $_.ProcessName -match '^Coal' }
if ($running) {
    throw "Coal LLC is currently running (PID $($running.Id)). Please close Coal LLC before switching mod packs!"
}

function Clear-HookCache {
    if (Test-Path $hooksZip) {
        Remove-Item $hooksZip -Force
        Write-Host "Cleared stale mod-hooks.zip (will regenerate cleanly on next launch)."
    }
}

function Backup-And-Clean-DevZips {
    if (-not (Test-Path $modsDir)) { return }
    $garethZips = Get-ChildItem $modsDir -Filter "gareth-*.zip"
    if ($garethZips.Count -gt 0) {
        if (-not (Test-Path $backupDir)) {
            New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
            Copy-Item (Join-Path $modsDir "*.zip") $backupDir -Force
            Write-Host "Backed up $((Get-ChildItem $backupDir -Filter '*.zip').Count) dev zips -> $backupDir"
        }
        foreach ($z in $garethZips) {
            Remove-Item $z.FullName -Force
        }
        Write-Host "Removed $($garethZips.Count) loose gareth-*.zip dev files from mods/ (eliminating conflicts with Nexus AIO packs)."
    }
    if (-not $KeepThirdPartyZips) {
        Get-ChildItem $modsDir -Filter "*.zip" | Remove-Item -Force
    }
}

if ($Mode -eq "RestoreDevZips") {
    if (-not (Test-Path $backupDir)) { throw "No backup found at $backupDir" }
    if (Test-Path $unpackedDir) { Remove-Item $unpackedDir -Recurse -Force }
    if (-not (Test-Path $modsDir)) { New-Item -ItemType Directory -Path $modsDir -Force | Out-Null }
    Copy-Item (Join-Path $backupDir "*.zip") $modsDir -Force
    Clear-HookCache
    Write-Host "Restored $((Get-ChildItem $modsDir -Filter '*.zip').Count) dev zips from $backupDir."
    exit 0
}

if ($Mode -eq "CleanForVortex") {
    Backup-And-Clean-DevZips
    if (Test-Path $unpackedDir) {
        Remove-Item $unpackedDir -Recurse -Force
        Write-Host "Cleared mods-unpacked/ so Vortex has a 100% clean slate."
    }
    Clear-HookCache
    Write-Host "Ready for Vortex! Install Coal LLC 2.0 (#37), Language Pack (#36), and Packs 01-07 via Vortex now."
    exit 0
}

# Mode: InstallNexusAIO — extracts the EXACT identical Nexus AIO zip files into mods-unpacked/
Add-Type -AssemblyName System.IO.Compression.FileSystem
Backup-And-Clean-DevZips
if (Test-Path $unpackedDir) { Remove-Item $unpackedDir -Recurse -Force }
New-Item -ItemType Directory -Path $unpackedDir -Force | Out-Null

$aioZips = @(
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

$extractedCount = 0
foreach ($relZip in $aioZips) {
    $fullZip = Join-Path $packsRoot $relZip
    if (-not (Test-Path $fullZip)) {
        Write-Warning "Skipping missing AIO zip: $fullZip"
        continue
    }
    $za = [System.IO.Compression.ZipFile]::OpenRead($fullZip)
    try {
        foreach ($entry in $za.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            $dest = Join-Path $steamGame ($entry.FullName.Replace('/', '\'))
            $destParent = Split-Path $dest -Parent
            if (-not (Test-Path $destParent)) { New-Item -ItemType Directory -Path $destParent -Force | Out-Null }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
        }
    } finally { $za.Dispose() }
    $extractedCount++
    Write-Host "Deployed Nexus AIO: $(Split-Path $fullZip -Leaf)"
}

Clear-HookCache
$modCount = (Get-ChildItem $unpackedDir -Directory).Count
$thirdParty = (Get-ChildItem $modsDir -Filter "*.zip" -ErrorAction SilentlyContinue).Count
Write-Host "`nSUCCESS! Workstation switched to exact Nexus AIO packs ($extractedCount packs -> $modCount mods in mods-unpacked/, $thirdParty third-party zips kept in mods/)."
