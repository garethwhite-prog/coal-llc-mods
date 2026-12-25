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

function Clear-HookCache {
    if (Test-Path $hooksZip) {
        Remove-Item $hooksZip -Force
        Write-Host "Cleared stale mod-hooks.zip (will regenerate cleanly on next launch)."
    }
}

function Backup-And-Clean-GarethZips {
    if (-not (Test-Path $modsDir)) { New-Item -ItemType Directory -Path $modsDir -Force | Out-Null }
    $garethZips = Get-ChildItem $modsDir -Filter "gareth-*.zip" -ErrorAction SilentlyContinue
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

# Mode: InstallNexusAIO — deploys all 9 Nexus pack zips cleanly into Coal LLC\mods\
Add-Type -AssemblyName System.IO.Compression.FileSystem
Backup-And-Clean-GarethZips

$multiModAIOs = @(
    "01_Core_Framework_And_Save_Suite\01_Core_Framework_And_Save_Suite_AIO.zip",
    "02_Beyond_Onyx_And_Endgame_Arsenal\02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip",
    "03_Heavy_Ordnance_Tanks_And_Airstrikes\03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip",
    "04_Custom_Classes_And_Professions\04_Custom_Classes_And_Professions_AIO.zip",
    "05_Custom_Maps_Biomes_And_Hazards\05_Custom_Maps_Biomes_And_Hazards_AIO.zip",
    "06_Workforce_Drones_And_Automation\06_Workforce_Drones_And_Automation_AIO.zip",
    "07_Mining_QoL_Logistics_And_Performance\07_Mining_QoL_Logistics_And_Performance_AIO.zip",
    "09_Coal_LLC_2_0\Coal_LLC_2_0_AIO.zip"
)

foreach ($relZip in $multiModAIOs) {
    $fullZip = Join-Path $packsRoot $relZip
    if (-not (Test-Path $fullZip)) { Write-Warning "Missing: $fullZip"; continue }
    $za = [System.IO.Compression.ZipFile]::OpenRead($fullZip)
    try {
        foreach ($entry in $za.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            $dest = Join-Path $steamGame ($entry.FullName.Replace('/', '\'))
            $pdir = Split-Path $dest -Parent
            if (-not (Test-Path $pdir)) { New-Item -ItemType Directory -Path $pdir -Force | Out-Null }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
        }
    } finally { $za.Dispose() }
    Write-Host "Deployed AIO pack: $(Split-Path $fullZip -Leaf)"
}

# Single-mod Pack 08 drops straight into Coal LLC\mods\
$p8 = Join-Path $packsRoot "08_Universal_Multi_Language_Pack\08_Universal_Multi_Language_Pack_v1.0.0.zip"
if (Test-Path $p8) {
    Copy-Item $p8 (Join-Path $modsDir "gareth-multi_language_mod.zip") -Force
    Write-Host "Deployed single-mod pack: 08_Universal_Multi_Language_Pack_v1.0.0.zip"
}

Clear-HookCache
$gCount = (Get-ChildItem $modsDir -Filter "gareth-*.zip").Count
$tCount = (Get-ChildItem $modsDir -Filter "*.zip").Count
Write-Host "`nSUCCESS! $gCount Gareth ModLoader zips + $($tCount - $gCount) third-party zips = $tCount total mods ready in Coal LLC\mods\!"
