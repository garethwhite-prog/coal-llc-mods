$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repo         = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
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
        Version     = "1.4.4"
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
        Version     = "1.4.0"
        DisplayName = "Pack 02: Beyond Onyx (Tiers 16-25) & Endgame Arsenal (AIO)"
        ZipFile     = "02_Beyond_Onyx_And_Endgame_Arsenal_AIO.zip"
        Description = "Beyond Onyx Tiers 16-25 (330+ weapons), Elemental Spirits (15 Water + 15 Fire + 15 Poison Orbitals), Endgame Arsenal, Lasers & Bouncing Balls for Coal LLC."
        LoadBefore  = @()
    }
    "03_Heavy_Ordnance_Tanks_And_Airstrikes" = @{
        Name        = "pack_03_heavy_ordnance_aio"
        Version     = "1.4.0"
        DisplayName = "Pack 03: Heavy Ordnance, Tanks & Airstrikes (AIO)"
        ZipFile     = "03_Heavy_Ordnance_Tanks_And_Airstrikes_AIO.zip"
        Description = "Heavy Ordnance, Armored Twin-Barrel Automated Turrets v2.0 (HD Sprites & Tracer VFX), 45 Elemental Tanks, Tactical Airstrikes, and Explosive Weapons for Coal LLC."
        LoadBefore  = @()
    }
    "04_Custom_Classes_And_Professions" = @{
        Name        = "pack_04_custom_classes_aio"
        Version     = "1.4.5"
        DisplayName = "Pack 04: Custom Classes & Professions Expansion (AIO)"
        ZipFile     = "04_Custom_Classes_And_Professions_AIO.zip"
        Description = "100% standalone Custom Classes & 15-Tier Professions Expansion (Jedi, Knight, Paladin, Pyromancer, Necromancer, Chrono, Voidweaver, Martial Legends, Debt Executioner)."
        LoadBefore  = @()
    }
    "05_Custom_Maps_Biomes_And_Hazards" = @{
        Name        = "pack_05_custom_maps_aio"
        Version     = "1.5.3"
        DisplayName = "Pack 05: Custom Maps, Biomes & Seismic Hazards (AIO)"
        ZipFile     = "05_Custom_Maps_Biomes_And_Hazards_AIO.zip"
        Description = "9-Mod Custom Mine Topologies & Biomes Pack (Lost Expedition, Tectonic Faultline, Living Canvas, Abyssal Trench, Diagonal Seams, Voxel Overworld Minecraft Map, Windows XP Bliss Map, Layer Shifts 6-12, and Seismic Hazards)."
        LoadBefore  = @()
    }
    "06_Workforce_Drones_And_Automation" = @{
        Name        = "pack_06_workforce_drones_aio"
        Version     = "1.4.4"
        DisplayName = "Pack 06: Workforce, Drones & Automation (AIO)"
        ZipFile     = "06_Workforce_Drones_And_Automation_AIO.zip"
        Description = "Expanded Workforce Tiers, Autonomous Drone Swarms, Overcharged Weapon Wingmen, and Smart Collector Logistics."
        LoadBefore  = @()
    }
    "07_Mining_QoL_Logistics_And_Performance" = @{
        Name        = "pack_07_mining_qol_aio"
        Version     = "2.8.2"
        DisplayName = "Pack 07: Mining QoL & Logistics Suite (AIO)"
        ZipFile     = "07_Mining_QoL_Logistics_And_Performance_AIO.zip"
        Description = "11-Mod Mining Quality-of-Life, Daytime Scrap & Amazon Same-Day Delivery (Hotkey B), Emergency Vacuum Deposit, Auto-Ladders, and Inventory Stack Suite."
        LoadBefore  = @()
    }
    "09_Coal_LLC_2_0" = @{
        Name        = "coal_llc_2_0_aio"
        Version     = "3.2.6"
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

# Global map of every bundled submod -> its Vortex-safe single-folder path inside its owning AIO pack
$subToPackResPath = @{}
foreach ($pk in $packMeta.Keys) {
    $ownerPackId = "gareth-$($packMeta[$pk].Name)"
    foreach ($sm in @($byPack[$pk])) {
        $subToPackResPath[$sm] = "res://mods-unpacked/$ownerPackId/submods/$sm"
    }
}
$textExts = @(".gd", ".tscn", ".tres", ".json", ".cfg", ".gdshader")

# 2. Build 100% VORTEX-PROOF Single-Folder Flat (ZERO nested .zip!) ModLoader AIOs for all 8 multi-mod Nexus packs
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
		var sub_script_path := "res://mods-unpacked/%s/submods/%s/_submod_main.gd" % [PACK_MOD_ID, sub_id]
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
    $safeHookPackerGd = @'

func _ready() -> void:
	_run_safe_hook_packer()

func _restore_any_mod_hooked() -> void:
	_ModLoaderHooks.any_mod_hooked = true

func _run_safe_hook_packer() -> void:
	if OS.has_feature("editor") or not _ModLoaderHooks.any_mod_hooked:
		return
	if Engine.has_meta("gareth_safe_hook_packer_done"):
		return
	Engine.set_meta("gareth_safe_hook_packer_done", true)

	# Prevent vanilla _ModLoaderModHookPacker.start() in ModLoader._ready() from crashing on active .gdc Autoloads (Gvars.gd / Game.gd) or wedging on corrupt zips
	_ModLoaderHooks.any_mod_hooked = false
	call_deferred("_restore_any_mod_hooked")

	var hook_pack_path: String = _ModLoaderPath.get_path_to_hook_pack()
	var needed_paths: Dictionary = ModLoaderStore.hooked_script_paths
	if needed_paths.is_empty():
		return

	var existing_files: Dictionary = {}
	var zip_valid: bool = false
	if FileAccess.file_exists(hook_pack_path):
		var zr := ZIPReader.new()
		if zr.open(hook_pack_path) == OK:
			zip_valid = true
			for f_entry in zr.get_files():
				existing_files[f_entry] = zr.read_file(f_entry)
			zr.close()
		else:
			ModLoaderLog.warning("SafeModHookPacker: Corrupt mod-hooks.zip detected; removing for clean rebuild.", PACK_MOD_ID)
			DirAccess.remove_absolute(hook_pack_path)
			_ModLoaderCache.remove_data("hooks")

	if zip_valid:
		var all_present: bool = true
		for s_path in needed_paths.keys():
			var rel_p: String = str(s_path).trim_prefix("res://")
			if not existing_files.has(rel_p):
				all_present = false
				break
			var content_txt: String = (existing_files[rel_p] as PackedByteArray).get_string_from_utf8()
			var c_hash := str(hash(str(s_path)))
			for m_name in needed_paths[s_path]:
				if not content_txt.contains("vanilla_%s_%s(" % [c_hash, str(m_name)]):
					all_present = false
					break
			if not all_present:
				break
		if all_present:
			_ModLoaderCache.update_data("hooks", {"hooked_script_paths": needed_paths})
			ModLoaderLog.info("SafeModHookPacker: Verified mod-hooks.zip is valid and up to date (%d scripts)." % needed_paths.size(), PACK_MOD_ID)
			return

	# Pure-text crash-proof decompile + hook generation (never calls ResourceLoader.load(..., CACHE_MODE_IGNORE) on live Autoloads!)
	var setup_utils: Object = load("res://addons/mod_loader/setup/setup_utils.gd")
	var ml_setup: Object = load("res://addons/mod_loader/mod_loader_setup.gd")
	var exe_path: String = OS.get_executable_path()
	var game_base_dir: String = setup_utils.get_local_folder_dir()
	var mod_loader_dir: String = game_base_dir + "addons/mod_loader/"
	var gdre_path: String = mod_loader_dir + ml_setup.get_gdre_path()
	var decomp_dir: String = mod_loader_dir + "decomp_safe/"
	if not DirAccess.dir_exists_absolute(decomp_dir):
		DirAccess.make_dir_recursive_absolute(decomp_dir)

	var cli_exe: String = setup_utils.get_cmd_line_arg_value("--exe-name")
	var cli_pck: String = setup_utils.get_cmd_line_arg_value("--pck-name")
	var exe_name: String = setup_utils.get_file_name_from_path(exe_path, false, true) if cli_exe == "" else cli_exe
	var pck_name: String = exe_name if cli_pck == "" else cli_pck
	var pck_path: String = game_base_dir.path_join(pck_name + ".pck")
	var injection_path: String = pck_path if FileAccess.file_exists(pck_path) else exe_path

	var rec_args: Array = ["--headless", "--recover=%s" % injection_path]
	var ext_args: Array = ["--headless", "--extract=%s" % injection_path]
	for s_path in needed_paths.keys():
		rec_args.push_back("--include=%sc" % str(s_path))
		ext_args.push_back("--include=%s.remap" % str(s_path))
	rec_args.push_back("--output=%s" % decomp_dir)
	ext_args.push_back("--output=%s" % decomp_dir)

	var out_sink: Array = []
	OS.execute(gdre_path, rec_args, out_sink)
	out_sink.clear()
	OS.execute(gdre_path, ext_args, out_sink)

	if not DirAccess.dir_exists_absolute(hook_pack_path.get_base_dir()):
		DirAccess.make_dir_recursive_absolute(hook_pack_path.get_base_dir())

	var tmp_zip: String = hook_pack_path + ".tmp"
	if FileAccess.file_exists(tmp_zip):
		DirAccess.remove_absolute(tmp_zip)

	var zw := ZIPPacker.new()
	if zw.open(tmp_zip, ZIPPacker.APPEND_CREATE) != OK:
		ModLoaderLog.error("SafeModHookPacker: Could not open temp zip at %s" % tmp_zip, PACK_MOD_ID)
		return

	var pp := _ModLoaderModHookPreProcessor.new()
	pp.process_begin()
	var built_count: int = 0

	for s_path_v in needed_paths.keys():
		var s_path := str(s_path_v)
		var rel_p := s_path.trim_prefix("res://")
		var raw_disk_p := decomp_dir + rel_p
		var raw_src := ""
		if FileAccess.file_exists(raw_disk_p):
			raw_src = FileAccess.get_file_as_string(raw_disk_p)
		elif FileAccess.file_exists(s_path):
			raw_src = FileAccess.get_file_as_string(s_path)
			var marker_idx := raw_src.find(_ModLoaderModHookPreProcessor.MOD_LOADER_HOOKS_START_STRING)
			if marker_idx != -1:
				raw_src = raw_src.substr(0, marker_idx)
		if raw_src.is_empty():
			continue

		var mask: Array = needed_paths[s_path]
		var hooked_src := _process_script_pure_text(pp, s_path, raw_src, mask)
		zw.start_file(rel_p)
		zw.write_file(hooked_src.to_utf8_buffer())
		zw.close_file()

		var raw_remap_p := raw_disk_p + ".remap"
		var remap_txt := '[remap]\n\npath="%s"\n' % s_path
		if FileAccess.file_exists(raw_remap_p):
			remap_txt = FileAccess.get_file_as_string(raw_remap_p).replace(".gdc", ".gd")
		zw.start_file(rel_p + ".remap")
		zw.write_file(remap_txt.to_utf8_buffer())
		zw.close_file()
		built_count += 1

	zw.close()

	if FileAccess.file_exists(hook_pack_path):
		DirAccess.remove_absolute(hook_pack_path)
	var ren_err := DirAccess.rename_absolute(tmp_zip, hook_pack_path)
	if ren_err != OK:
		var bytes := FileAccess.get_file_as_bytes(tmp_zip)
		var wf := FileAccess.open(hook_pack_path, FileAccess.WRITE)
		if wf != null:
			wf.store_buffer(bytes)
			wf.close()
		DirAccess.remove_absolute(tmp_zip)

	_ModLoaderCache.update_data("hooks", {"hooked_script_paths": needed_paths})
	_ModLoaderCache.save_to_file()
	ModLoaderLog.info("SafeModHookPacker: Successfully built mod-hooks.zip (%d hooked scripts, 0 crashes)." % built_count, PACK_MOD_ID)
	ModLoader.new_hooks_created.emit()

func _process_script_pure_text(pp: _ModLoaderModHookPreProcessor, path: String, source_code: String, method_mask: Array) -> String:
	var class_prefix := str(hash(path))
	var full_prefix := "vanilla_%s_" % class_prefix
	var indent := _ModLoaderModHookPreProcessor._detect_indentation(source_code)
	var getters_setters := pp.collect_getters_and_setters(source_code)
	var additions := ""
	var processed_names: Dictionary = {}

	for m_v in method_mask:
		var m_name := str(m_v)
		if processed_names.has(m_name) or getters_setters.has(m_name):
			continue
		if source_code.contains("func %s%s(" % [full_prefix, m_name]):
			processed_names[m_name] = true
			continue

		var func_def: RegExMatch = _ModLoaderModHookPreProcessor.match_func_with_whitespace(m_name, source_code)
		var is_static := false
		var found_top := false
		var guard := 200
		while func_def != null and guard > 0:
			guard -= 1
			var line_start := source_code.rfind("\n", func_def.get_start()) + 1
			var prefix_txt := source_code.substr(line_start, func_def.get_start() - line_start)
			if prefix_txt == "":
				is_static = false
				found_top = true
				break
			elif prefix_txt.strip_edges() == "static" and prefix_txt.begins_with("static"):
				is_static = true
				found_top = true
				break
			func_def = _ModLoaderModHookPreProcessor.match_func_with_whitespace(m_name, source_code, func_def.get_end())

		if not found_top or func_def == null:
			continue
		var m_start_idx := _ModLoaderModHookPreProcessor.get_index_at_method_start(m_name, source_code)
		if m_start_idx != -1 and not _ModLoaderModHookPreProcessor.is_func_marked_moddable(m_start_idx, source_code):
			continue

		var open_paren := func_def.get_end() - 1
		var close_paren := _ModLoaderModHookPreProcessor.get_closing_paren_index(open_paren, source_code)
		var body_start := _ModLoaderModHookPreProcessor.get_func_body_start_index(close_paren, source_code)
		if close_paren == -1 or body_start == -1:
			continue
		var func_body: RegExMatch = pp.match_method_body(m_name, body_start, source_code)
		if func_body == null:
			continue

		var is_async := pp.is_func_async(func_body.get_string())
		var can_ret := pp.can_return(source_code, m_name, close_paren, body_start)
		var raw_params := source_code.substr(open_paren + 1, close_paren - open_paren - 1).strip_edges().replace("\r", "").replace("\n", " ").replace("\t", " ")
		var arg_names := _extract_arg_names(raw_params)
		var ret_type := _extract_ret_type(source_code, close_paren, body_start)
		var hook_id := _ModLoaderHooks.get_hook_hash(path, m_name)

		var hook_str := _ModLoaderModHookPreProcessor.build_mod_hook_string(
			m_name,
			arg_names,
			raw_params,
			ret_type,
			indent,
			can_ret,
			is_static,
			is_async,
			hook_id,
			full_prefix,
			false
		)
		source_code = pp.edit_vanilla_method(m_name, source_code, func_def, func_body, full_prefix)
		additions += "\n%s" % hook_str
		processed_names[m_name] = true

	if additions != "":
		source_code = "%s\n%s\n%s" % [source_code, _ModLoaderModHookPreProcessor.MOD_LOADER_HOOKS_START_STRING, additions]
	return source_code

func _extract_arg_names(params_str: String) -> String:
	if params_str.is_empty():
		return ""
	var names := PackedStringArray()
	var depth := 0
	var quote_ch := ""
	var cur := ""
	for i in range(params_str.length()):
		var ch := params_str[i]
		if quote_ch != "":
			cur += ch
			if ch == quote_ch and (i == 0 or params_str[i - 1] != "\\"):
				quote_ch = ""
			continue
		if ch == '"' or ch == "'":
			quote_ch = ch
			cur += ch
		elif ch == "(" or ch == "[" or ch == "{":
			depth += 1
			cur += ch
		elif ch == ")" or ch == "]" or ch == "}":
			depth = maxi(0, depth - 1)
			cur += ch
		elif ch == "," and depth == 0:
			var nm := cur.split(":")[0].split("=")[0].strip_edges()
			if not nm.is_empty():
				names.append(nm)
			cur = ""
		else:
			cur += ch
	var last_nm := cur.split(":")[0].split("=")[0].strip_edges()
	if not last_nm.is_empty():
		names.append(last_nm)
	return ", ".join(names)

func _extract_ret_type(source_code: String, close_paren: int, body_start: int) -> String:
	if close_paren < 0 or body_start <= close_paren:
		return ""
	var zone := source_code.substr(close_paren + 1, (body_start - 1) - (close_paren + 1))
	var c_idx := zone.find("#")
	if c_idx != -1:
		zone = zone.substr(0, c_idx)
	var a_idx := zone.find("->")
	if a_idx == -1:
		return ""
	var rt := zone.substr(a_idx + 2).strip_edges()
	return "" if rt == "void" else rt
'@
    $masterModMain = $masterModMain + $safeHookPackerGd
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
                    $targetEntry = "mods-unpacked/$packId/submods/$subId/_submod_main.gd"
                } elseif ($relInsideMod -eq "manifest.json") {
                    $targetEntry = "mods-unpacked/$packId/submods/$subId/_submod_manifest.json"
                } else {
                    $targetEntry = "mods-unpacked/$packId/submods/$subId/$relInsideMod"
                }
                if ($textExts -contains $_.Extension.ToLowerInvariant()) {
                    $txt = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8)
                    # Rewrite ModLoaderMod.get_unpacked_dir() calls inside bundled submods to the Vortex-safe submods folder
                    $txt = $txt.Replace("ModLoaderMod.get_unpacked_dir().path_join(", "`"res://mods-unpacked/$packId/submods`".path_join(")
                    $txt = $txt.Replace("ModLoaderMod.get_unpacked_dir() + `"/`"", "`"res://mods-unpacked/$packId/submods/`"")
                    # Rewrite every bundled submod res://mods-unpacked/<id>/ path to its Vortex-safe single-folder path
                    foreach ($kv in $subToPackResPath.GetEnumerator()) {
                        $oldP = "res://mods-unpacked/$($kv.Key)/"
                        if ($txt.Contains($oldP)) {
                            $txt = $txt.Replace($oldP, "$($kv.Value)/")
                        }
                    }
                    Add-BytesToZip $za $targetEntry ($utf8NoBom.GetBytes($txt))
                } else {
                    Add-BytesToZip $za $targetEntry ([System.IO.File]::ReadAllBytes($_.FullName))
                }
            }
        }
    } finally {
        $za.Dispose()
        $fs.Dispose()
    }

    # Verify Vortex-proof single-folder flat archive invariants
    $verifyZip = [System.IO.Compression.ZipFile]::OpenRead($outZip)
    try {
        $nestedZips = @($verifyZip.Entries | Where-Object { $_.FullName -match '\.zip$' }).Count
        $modMains   = @($verifyZip.Entries | Where-Object { $_.FullName -match '^mods-unpacked/[^/]+/mod_main\.gd$' })
        $manifests  = @($verifyZip.Entries | Where-Object { $_.Name -eq 'manifest.json' })
        $stray      = @($verifyZip.Entries | Where-Object { $_.FullName -ne 'manifest.json' -and -not $_.FullName.StartsWith("mods-unpacked/$packId/") }).Count
        if ($nestedZips -ne 0) { throw "Nested zip detected in $outZip!" }
        if ($modMains.Count -ne 1) { throw "Expected 1 depth-3 mod_main.gd in $outZip, got $($modMains.Count)!" }
        if ($manifests.Count -ne 2) { throw "Expected 2 manifest.json in $outZip, got $($manifests.Count)!" }
        if ($stray -ne 0) { throw "Found $stray entries outside mods-unpacked/$packId/ in $outZip (Vortex would strip them)!" }
        $kb = [Math]::Round((Get-Item $outZip).Length / 1KB, 1)
        Write-Host ("VERIFIED VORTEX-SAFE FLAT AIO: {0} ({1} submods, {2} entries, 0 stray, 0 nested zips, {3} KB)" -f $meta.ZipFile, $submods.Count, $verifyZip.Entries.Count, $kb)
    } finally {
        $verifyZip.Dispose()
    }
}
