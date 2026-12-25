$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repo         = "C:\Dev\coal-llc-mods"
$modsUnpacked = Join-Path $repo "mods-unpacked"
$modsZipDir   = Join-Path $repo "mods"
$packsRoot    = Join-Path $repo "dist\nexus_packs"
$mapPath      = Join-Path $repo "nexus_publish_map.json"
if (-not (Test-Path $mapPath)) { $mapPath = Join-Path $packsRoot "nexus_publish_map.json" }
$mapObj       = Get-Content $mapPath -Raw | ConvertFrom-Json
$utf8NoBom    = New-Object System.Text.UTF8Encoding($false)

function Add-BytesToZip($zipArchive, [string]$entryPath, [byte[]]$bytes) {
    $normPath = $entryPath.Replace('\', '/')
    $entry = $zipArchive.CreateEntry($normPath, [System.IO.Compression.CompressionLevel]::Optimal)
    $outS = $entry.Open()
    try {
        $outS.Write($bytes, 0, $bytes.Length)
    } finally {
        $outS.Dispose()
    }
}

function Build-IndividualModZip([string]$modId) {
    $srcRoot = Join-Path $modsUnpacked $modId
    $outZip  = Join-Path $modsZipDir "$modId.zip"
    if (Test-Path $outZip) { Remove-Item $outZip -Force }
    $fs = [System.IO.File]::Create($outZip)
    $za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        Get-ChildItem $srcRoot -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($srcRoot.Length + 1).Replace('\', '/')
            Add-BytesToZip $za $rel ([System.IO.File]::ReadAllBytes($_.FullName))
        }
    } finally {
        $za.Dispose()
        $fs.Dispose()
    }
}

# Topological sort of submods within a pack based on manifest dependencies & load_before
function Get-OrderedSubmods([string[]]$modIds) {
    $set = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($id in $modIds) { [void]$set.Add($id) }

    # Priority boost for core/foundation mods first
    $edges = @{}
    $inDeg = @{}
    foreach ($id in $modIds) {
        $edges[$id] = New-Object System.Collections.Generic.List[string]
        $inDeg[$id] = 0
    }

    foreach ($id in $modIds) {
        $mfPath = Join-Path $modsUnpacked "$id\mods-unpacked\$id\manifest.json"
        if (-not (Test-Path $mfPath)) { $mfPath = Join-Path $modsUnpacked "$id\manifest.json" }
        if (Test-Path $mfPath) {
            $mf = Get-Content $mfPath -Raw | ConvertFrom-Json
            foreach ($dep in @($mf.dependencies)) {
                if ($dep -and $set.Contains([string]$dep) -and -not $edges[[string]$dep].Contains($id)) {
                    $edges[[string]$dep].Add($id)
                    $inDeg[$id]++
                }
            }
            if ($mf.extra -and $mf.extra.godot) {
                foreach ($optDep in @($mf.extra.godot.optional_dependencies)) {
                    if ($optDep -and $set.Contains([string]$optDep) -and -not $edges[[string]$optDep].Contains($id)) {
                        $edges[[string]$optDep].Add($id)
                        $inDeg[$id]++
                    }
                }
                foreach ($lb in @($mf.extra.godot.load_before)) {
                    if ($lb -and $set.Contains([string]$lb) -and -not $edges[$id].Contains([string]$lb)) {
                        $edges[$id].Add([string]$lb)
                        $inDeg[[string]$lb]++
                    }
                }
            }
        }
    }

    $queue = New-Object System.Collections.Generic.List[string]
    foreach ($id in ($modIds | Sort-Object)) {
        if ($inDeg[$id] -eq 0) { $queue.Add($id) }
    }

    $ordered = New-Object System.Collections.Generic.List[string]
    while ($queue.Count -gt 0) {
        $cur = $queue[0]
        $queue.RemoveAt(0)
        $ordered.Add($cur)
        foreach ($nxt in $edges[$cur]) {
            $inDeg[$nxt]--
            if ($inDeg[$nxt] -eq 0) { $queue.Add($nxt) }
        }
    }
    foreach ($id in ($modIds | Sort-Object)) {
        if (-not $ordered.Contains($id)) { $ordered.Add($id) }
    }
    return $ordered.ToArray()
}

$packMeta = @{
    "01_Core_Framework_And_Save_Suite" = @{
        Name        = "pack_01_core_framework_aio"
        Version     = "1.4.2"
        DisplayName = "Pack 01: Core Framework & Save Suite (AIO)"
        ZipFile     = "01_Core_Framework_And_Save_Suite_AIO.zip"
        Description = "Core Framework, Multi-Profile Save Suite, Settings Persistence, and Shared Balance Registry for Coal LLC."
        LoadBefore  = @(
            "gareth-pack_02_beyond_onyx_aio",
            "gareth-pack_03_heavy_ordnance_aio",
            "gareth-pack_04_custom_classes_aio",
            "gareth-pack_05_custom_maps_aio",
            "gareth-pack_06_workforce_drones_aio",
            "gareth-pack_07_mining_qol_aio",
            "gareth-coal_llc_2_0_aio"
        )
    }
    "02_Beyond_Onyx_And_Endgame_Arsenal" = @{
        Name        = "pack_02_beyond_onyx_aio"
        Version     = "1.3.2"
        DisplayName = "Pack 02: Beyond Onyx (Tiers 16-25) & Endgame Arsenal (AIO)"
        ZipFile     = "02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip"
        Description = "Beyond Onyx Tiers 16-25 (330+ weapons) and Endgame Arsenal expansion for Coal LLC."
        LoadBefore  = @()
    }
    "03_Heavy_Ordnance_Tanks_And_Airstrikes" = @{
        Name        = "pack_03_heavy_ordnance_aio"
        Version     = "1.3.2"
        DisplayName = "Pack 03: Heavy Ordnance, Tanks & Airstrikes (AIO)"
        ZipFile     = "03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip"
        Description = "Heavy Ordnance, Armored Tanks, Tactical Airstrikes, and Explosive Weapons for Coal LLC."
        LoadBefore  = @()
    }
    "04_Custom_Classes_And_Professions" = @{
        Name        = "pack_04_custom_classes_aio"
        Version     = "1.4.3"
        DisplayName = "Pack 04: Custom Classes & Professions Expansion (AIO)"
        ZipFile     = "04_Custom_Classes_And_Professions_AIO.zip"
        Description = "100% standalone Custom Classes & 15-Tier Professions Expansion (Jedi, Knight, Paladin, Pyromancer, Necromancer, Chrono, Voidweaver, Martial Legends, Debt Executioner)."
        LoadBefore  = @()
    }
    "05_Custom_Maps_Biomes_And_Hazards" = @{
        Name        = "pack_05_custom_maps_aio"
        Version     = "1.4.0"
        DisplayName = "Pack 05: Custom Maps, Biomes & Seismic Hazards (AIO)"
        ZipFile     = "05_Custom_Maps_Biomes_And_Hazards_AIO.zip"
        Description = "Custom Mine Topologies, Biomes, Tectonic Faultlines, and Subterranean Events for Coal LLC."
        LoadBefore  = @()
    }
    "06_Workforce_Drones_And_Automation" = @{
        Name        = "pack_06_workforce_drones_aio"
        Version     = "1.4.3"
        DisplayName = "Pack 06: Workforce, Drones & Automation (AIO)"
        ZipFile     = "06_Workforce_Drones_And_Automation_AIO.zip"
        Description = "Expanded Workforce Tiers, Autonomous Drone Swarms, Overcharged Weapon Wingmen, and Smart Collector Logistics."
        LoadBefore  = @()
    }
    "07_Mining_QoL_Logistics_And_Performance" = @{
        Name        = "pack_07_mining_qol_aio"
        Version     = "2.7.3"
        DisplayName = "Pack 07: Mining QoL & Logistics Suite (AIO)"
        ZipFile     = "07_Mining_QoL_Logistics_And_Performance_AIO.zip"
        Description = "10-Mod Mining Quality-of-Life, Emergency Vacuum Deposit, Layer Shifts, Auto-Ladders, and Inventory Stack Suite."
        LoadBefore  = @()
    }
    "09_Coal_LLC_2_0" = @{
        Name        = "coal_llc_2_0_aio"
        Version     = "3.2.0"
        DisplayName = "Coal LLC 2.0 - Next-Gen Sequel Edition (AIO)"
        ZipFile     = "Coal_LLC_2_0_AIO.zip"
        Description = "100% Standalone Next-Gen Sequel Overhaul: Industrial Automation (Conveyors, Blast Furnaces, Seismic Thumpers, Quantum Pylons), Roguelite Boardroom Relic Drafts & Flash Contracts, Dynamic Dusk/Biomes & All-HD Remaster, 32GB High-RAM 144 FPS Engine (F3 HUD), and Twin-Stick Controller Support."
        LoadBefore  = @()
    }
}

# Group published mods by pack
$byPack = @{}
foreach ($prop in $mapObj.PSObject.Properties) {
    $modId = $prop.Name
    $pack  = $prop.Value.pack
    if (-not $byPack.ContainsKey($pack)) {
        $byPack[$pack] = New-Object System.Collections.Generic.List[string]
    }
    if (-not $byPack[$pack].Contains($modId)) {
        $byPack[$pack].Add($modId)
    }
}

# Ensure Coal LLC 2.0 explicitly has all 5 flagship mods in deterministic engine-first order
$byPack["09_Coal_LLC_2_0"] = New-Object System.Collections.Generic.List[string]
foreach ($m2 in @(
    "gareth-hardware_booster_mod",
    "gareth-visual_overhaul_mod",
    "gareth-controller_support_mod",
    "gareth-industrial_automation_mod",
    "gareth-roguelite_directives_mod"
)) {
    $byPack["09_Coal_LLC_2_0"].Add($m2)
}

# 1. Rebuild all individual dev zips in repo/mods/
$indCount = 0
foreach ($packKey in ($byPack.Keys | Sort-Object)) {
    foreach ($m in $byPack[$packKey]) {
        if (Test-Path (Join-Path $modsUnpacked $m)) {
            Build-IndividualModZip $m
            $indCount++
        }
    }
}
Write-Host "Built $indCount individual ModLoader zips in repo/mods/."

# 2. Build 100% FLAT (ZERO nested .zip!) Single-Archive ModLoader AIOs for all 8 multi-mod Nexus packs
foreach ($packKey in ($packMeta.Keys | Sort-Object)) {
    $meta    = $packMeta[$packKey]
    $packId  = "gareth-$($meta.Name)"
    $submods = @($byPack[$packKey])
    if ($packKey -ne "09_Coal_LLC_2_0") {
        $submods = Get-OrderedSubmods $submods
    }

    $packDir = Join-Path $packsRoot $packKey
    if (-not (Test-Path $packDir)) { New-Item -ItemType Directory -Path $packDir -Force | Out-Null }
    $outZip  = Join-Path $packDir $meta.ZipFile
    if (Test-Path $outZip) { Remove-Item $outZip -Force }

    # Build clean ModLoader 7.0.1 manifest.json
    $manifestHashtable = [ordered]@{
        name           = $meta.Name
        namespace      = "gareth"
        version_number = $meta.Version
        description    = $meta.Description
        website_url    = "https://github.com/garethwhite-prog/coal-llc-mods"
        dependencies   = @()
        extra          = [ordered]@{
            godot = [ordered]@{
                display_name                  = $meta.DisplayName
                authors                       = @("Gareth White")
                optional_dependencies         = @()
                compatible_game_version       = @("1.4.1.1")
                compatible_mod_loader_version = @("7.0.1")
                incompatibilities             = @()
                load_before                   = $meta.LoadBefore
                tags                          = @("Coal LLC", "AIO", "Gareth White")
                config_schema                 = @{}
                description_rich              = ""
                image                         = $null
            }
        }
    }
    $manifestJson  = ($manifestHashtable | ConvertTo-Json -Depth 8)
    $manifestBytes = $utf8NoBom.GetBytes($manifestJson)

    # Build master mod_main.gd (tabs-only, UTF-8 no BOM, clean Godot 4 GDScript)
    $submodLiterals = ($submods | ForEach-Object { "`t`"$_`"" }) -join ",`n"
    $masterModMain = @"
extends Node

const PACK_MOD_ID := "$packId"
const SUBMODS := [
$submodLiterals
]

func _init() -> void:
	var parent_mod_data = null
	if ModLoaderStore and ModLoaderStore.mod_data.has(PACK_MOD_ID):
		parent_mod_data = ModLoaderStore.mod_data[PACK_MOD_ID]

	var loaded_submods: int = 0
	for sub_id in SUBMODS:
		if ModLoaderStore and ModLoaderStore.mod_data.has(sub_id):
			ModLoaderLog.info("Skipping bundled submod %s (already loaded standalone)." % sub_id, PACK_MOD_ID)
			continue
		var sub_script_path := "res://mods-unpacked/%s/_submod_main.gd" % sub_id
		if not ResourceLoader.exists(sub_script_path) and not FileAccess.file_exists(sub_script_path):
			ModLoaderLog.error("Missing bundled submod script: %s" % sub_script_path, PACK_MOD_ID)
			continue
		if ModLoaderStore and parent_mod_data != null:
			ModLoaderStore.mod_data[sub_id] = parent_mod_data
		var sub_script: GDScript = ResourceLoader.load(sub_script_path)
		if sub_script == null:
			ModLoaderLog.error("Failed to compile bundled submod script: %s" % sub_script_path, PACK_MOD_ID)
			continue
		var sub_instance: Node = sub_script.new()
		sub_instance.name = sub_id
		if ModLoaderStore:
			ModLoaderStore.saved_mod_mains[sub_script_path] = sub_instance
		add_child(sub_instance, true)
		loaded_submods += 1

	ModLoaderLog.info("Initialized %d/%d bundled mods in %s (%s)." % [loaded_submods, SUBMODS.size(), PACK_MOD_ID, "$($meta.Version)"], PACK_MOD_ID)
"@
    $masterModMain = $masterModMain.Replace("`r`n", "`n")
    $masterBytes   = $utf8NoBom.GetBytes($masterModMain)

    $fs = [System.IO.File]::Create($outZip)
    $za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        # Master root manifest + master mod folder FIRST so ModLoader zip scanner sees them immediately
        Add-BytesToZip $za "manifest.json" $manifestBytes
        Add-BytesToZip $za "mods-unpacked/$packId/manifest.json" $manifestBytes
        Add-BytesToZip $za "mods-unpacked/$packId/mod_main.gd" $masterBytes

        foreach ($subId in $submods) {
            $subUnpackedDir = Join-Path $modsUnpacked "$subId\mods-unpacked\$subId"
            if (-not (Test-Path $subUnpackedDir)) {
                throw "Missing unpacked mod folder: $subUnpackedDir"
            }
            Get-ChildItem $subUnpackedDir -Recurse -File | ForEach-Object {
                $relInsideMod = $_.FullName.Substring($subUnpackedDir.Length + 1).Replace('\', '/')
                if ($relInsideMod -eq "mod_main.gd") {
                    $targetEntry = "mods-unpacked/$subId/_submod_main.gd"
                } elseif ($relInsideMod -eq "manifest.json") {
                    $targetEntry = "mods-unpacked/$subId/_submod_manifest.json"
                } else {
                    $targetEntry = "mods-unpacked/$subId/$relInsideMod"
                }
                Add-BytesToZip $za $targetEntry ([System.IO.File]::ReadAllBytes($_.FullName))
            }
        }
    } finally {
        $za.Dispose()
        $fs.Dispose()
    }

    # Verify flat archive invariants
    $verifyZip = [System.IO.Compression.ZipFile]::OpenRead($outZip)
    try {
        $nestedZips = @($verifyZip.Entries | Where-Object { $_.FullName -match '\.zip$' }).Count
        $modMains   = @($verifyZip.Entries | Where-Object { $_.FullName -match '^mods-unpacked/[^/]+/mod_main\.gd$' })
        $manifests  = @($verifyZip.Entries | Where-Object { $_.Name -eq 'manifest.json' })
        if ($nestedZips -ne 0) { throw "Nested zip detected in $outZip!" }
        if ($modMains.Count -ne 1) { throw "Expected 1 depth-3 mod_main.gd in $outZip, got $($modMains.Count)!" }
        if ($manifests.Count -ne 2) { throw "Expected 2 manifest.json in $outZip, got $($manifests.Count)!" }
        $kb = [Math]::Round((Get-Item $outZip).Length / 1KB, 1)
        Write-Host ("VERIFIED FLAT AIO: {0} ({1} submods, {2} entries, 0 nested zips, {3} KB)" -f $meta.ZipFile, $submods.Count, $verifyZip.Entries.Count, $kb)
    } finally {
        $verifyZip.Dispose()
    }
}
