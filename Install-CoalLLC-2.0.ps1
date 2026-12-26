<#
.SYNOPSIS
    1-Click Installer & Updater for Coal LLC 2.0 & Gareth's 9-Pack Mod Suite.
.DESCRIPTION
    Auto-detects your Steam Coal LLC installation across all Steam libraries,
    downloads verified flat AIO archives straight from GitHub, clears stale
    ModLoader hook caches (rebuilt cleanly by embedded SafeModHookPacker), and
    guides you if Godot ModLoader 7.0.1 is not yet installed.
#>
[CmdletBinding()]
param(
    [ValidateSet("", "Essential", "Full")]
    [string]$Preset = "",
    [string]$GameDir = ""
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem

$RawBase = "https://raw.githubusercontent.com/garethwhite-prog/coal-llc-mods/main/dist/nexus_packs"

$EssentialPacks = @(
    @{ Label = "Coal LLC 2.0 - Next-Gen Sequel Edition"; Rel = "09_Coal_LLC_2_0/Coal_LLC_2_0_AIO.zip"; File = "Coal_LLC_2_0_AIO.zip" },
    @{ Label = "Universal Language Pack (28 Languages)"; Rel = "08_Universal_Multi_Language_Pack/08_Universal_Multi_Language_Pack_v1.0.0.zip"; File = "08_Universal_Multi_Language_Pack_v1.0.0.zip" }
)

$AllPacks = @(
    @{ Label = "Pack 01: Core Framework & Save Suite";      Rel = "01_Core_Framework_And_Save_Suite/01_Core_Framework_And_Save_Suite_AIO.zip"; File = "01_Core_Framework_And_Save_Suite_AIO.zip" },
    @{ Label = "Pack 02: Beyond Onyx & Endgame Arsenal";    Rel = "02_Beyond_Onyx_And_Endgame_Arsenal/02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip"; File = "02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip" },
    @{ Label = "Pack 03: Heavy Ordnance & Tanks";           Rel = "03_Heavy_Ordnance_Tanks_And_Airstrikes/03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip"; File = "03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip" },
    @{ Label = "Pack 04: Custom Classes & Professions";     Rel = "04_Custom_Classes_And_Professions/04_Custom_Classes_And_Professions_AIO.zip"; File = "04_Custom_Classes_And_Professions_AIO.zip" },
    @{ Label = "Pack 05: Custom Maps, Biomes & Hazards";    Rel = "05_Custom_Maps_Biomes_And_Hazards/05_Custom_Maps_Biomes_And_Hazards_AIO.zip"; File = "05_Custom_Maps_Biomes_And_Hazards_AIO.zip" },
    @{ Label = "Pack 06: Workforce, Drones & Automation";   Rel = "06_Workforce_Drones_And_Automation/06_Workforce_Drones_And_Automation_AIO.zip"; File = "06_Workforce_Drones_And_Automation_AIO.zip" },
    @{ Label = "Pack 07: Mining QoL & Logistics";           Rel = "07_Mining_QoL_Logistics_And_Performance/07_Mining_QoL_Logistics_And_Performance_AIO.zip"; File = "07_Mining_QoL_Logistics_And_Performance_AIO.zip" },
    @{ Label = "Pack 08: Universal Language Pack (28 Lang)";Rel = "08_Universal_Multi_Language_Pack/08_Universal_Multi_Language_Pack_v1.0.0.zip"; File = "08_Universal_Multi_Language_Pack_v1.0.0.zip" },
    @{ Label = "Pack 09: Coal LLC 2.0 - Next-Gen Edition";  Rel = "09_Coal_LLC_2_0/Coal_LLC_2_0_AIO.zip"; File = "Coal_LLC_2_0_AIO.zip" }
)

function Find-CoalLLCDirectory {
    $candidates = New-Object System.Collections.Generic.List[string]
    $candidates.Add("C:\Program Files (x86)\Steam\steamapps\common\Coal LLC")
    $candidates.Add("C:\Program Files\Steam\steamapps\common\Coal LLC")

    try {
        $steamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name "SteamPath" -ErrorAction SilentlyContinue).SteamPath
        if ($steamPath) {
            $steamPath = $steamPath.Replace('/', '\')
            $candidates.Add((Join-Path $steamPath "steamapps\common\Coal LLC"))
            $vdf = Join-Path $steamPath "steamapps\libraryfolders.vdf"
            if (Test-Path $vdf) {
                $content = Get-Content $vdf -Raw
                $matches = [regex]::Matches($content, '"path"\s+"([^"]+)"')
                foreach ($m in $matches) {
                    $lib = $m.Groups[1].Value.Replace('\\', '\')
                    $candidates.Add((Join-Path $lib "steamapps\common\Coal LLC"))
                }
            }
        }
    } catch { }

    foreach ($c in ($candidates | Select-Object -Unique)) {
        if ((Test-Path $c) -and ((Test-Path (Join-Path $c "Coal LLC.exe")) -or (Test-Path (Join-Path $c "Coal LLC")))) {
            return $c
        }
    }
    return ""
}

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Yellow
Write-Host "   COAL LLC 2.0 - 1-CLICK MOD SUITE INSTALLER (Devion Ltd)" -ForegroundColor Yellow
Write-Host "==================================================================" -ForegroundColor Yellow
Write-Host ""

# 1. Make sure Coal LLC isn't running
$running = Get-Process -Name "Coal LLC*" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[!] Coal LLC is currently running. Please close the game first, then re-run this installer." -ForegroundColor Red
    return
}

# 2. Locate Coal LLC directory
if (-not $GameDir) {
    $GameDir = Find-CoalLLCDirectory
}
if (-not $GameDir -or -not (Test-Path $GameDir)) {
    $GameDir = Read-Host "Could not auto-detect Coal LLC. Paste your Coal LLC Steam folder path"
}
if (-not (Test-Path $GameDir)) {
    Write-Host "[!] Folder not found: $GameDir" -ForegroundColor Red
    return
}

$modsRoot = Join-Path $GameDir "Coal LLC"
$modsDir  = Join-Path $modsRoot "mods"
if (-not (Test-Path $modsDir)) {
    New-Item -ItemType Directory -Path $modsDir -Force | Out-Null
}
Write-Host "[OK] Coal LLC folder : $GameDir" -ForegroundColor Green
Write-Host "[OK] Mods directory  : $modsDir" -ForegroundColor Green

# 3. Check if Godot ModLoader appears to be installed
$hasModLoader = (Test-Path (Join-Path $GameDir "override.cfg")) -or (Test-Path (Join-Path $modsRoot "mod-hooks.zip")) -or ((Get-ChildItem $GameDir -Filter "*mod*loader*" -ErrorAction SilentlyContinue).Count -gt 0)
if (-not $hasModLoader) {
    Write-Host ""
    Write-Host "[NOTE] Godot ModLoader 7.0.1 was not detected in this folder yet." -ForegroundColor Cyan
    Write-Host "       Remember to install Godot ModLoader (or use Vortex with Der-Floh's Coal LLC extension)" -ForegroundColor Cyan
    Write-Host "       before launching so Coal LLC loads the mods in Coal LLC\mods\." -ForegroundColor Cyan
}

# 4. Choose preset
if (-not $Preset) {
    Write-Host ""
    Write-Host "Select installation preset:" -ForegroundColor White
    Write-Host "  [1] Coal LLC 2.0 Essential (Standalone Coal LLC 2.0 + 28-Language Pack)" -ForegroundColor Cyan
    Write-Host "  [2] Complete 9-Pack Suite  (All 69 Mods - HD Visuals, Classes, Maps, Drones, Automation & QoL)" -ForegroundColor Green
    $choice = Read-Host "Enter 1 or 2 (default: 2)"
    if ($choice -eq "1") { $Preset = "Essential" } else { $Preset = "Full" }
}

$selected = if ($Preset -eq "Essential") { $EssentialPacks } else { $AllPacks }

Write-Host ""
Write-Host "Downloading $($selected.Count) verified flat AIO archives from GitHub..." -ForegroundColor Yellow

$okCount = 0
foreach ($pack in $selected) {
    $url = "$RawBase/$($pack.Rel)"
    $dst = Join-Path $modsDir $pack.File
    $tmp = "$dst.download"
    Write-Host "  -> $($pack.Label)..." -NoNewline
    try {
        Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing
        # Verify archive integrity before replacing live file
        $za = [System.IO.Compression.ZipFile]::OpenRead($tmp)
        $entryCount = $za.Entries.Count
        $za.Dispose()
        if ($entryCount -le 0) { throw "Archive contained 0 entries." }
        Move-Item -Path $tmp -Destination $dst -Force
        Write-Host " OK ($entryCount entries)" -ForegroundColor Green
        $okCount++
    } catch {
        if (Test-Path $tmp) { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
        Write-Host " FAILED: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 5. Clear stale hook cache so embedded SafeModHookPacker rebuilds cleanly on next launch
$hookZip = Join-Path $modsRoot "mod-hooks.zip"
if (Test-Path $hookZip) {
    Remove-Item $hookZip -Force -ErrorAction SilentlyContinue
    Write-Host "[OK] Cleared old mod-hooks.zip (SafeModHookPacker will auto-rebuild on launch)." -ForegroundColor DarkGray
}
$cacheJson = Join-Path $env:APPDATA "Godot\app_userdata\Coal LLC\mod_loader_cache.json"
if (Test-Path $cacheJson) {
    Remove-Item $cacheJson -Force -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Green
Write-Host "   DONE! Installed $okCount / $($selected.Count) packs into Coal LLC\mods\" -ForegroundColor Green
Write-Host "   Launch Coal LLC via Steam and enjoy!" -ForegroundColor Green
Write-Host "   Support development: https://buymeacoffee.com/devionltd" -ForegroundColor Yellow
Write-Host "==================================================================" -ForegroundColor Green
Write-Host ""
