class_name ModRegistry
extends RefCounted

const CORE_MODS: Array[String] = [
	"gareth-mod_manager_mod",
	"gareth-multisave_mod",
	"gareth-game_speed_mod",
	"gareth-lost_expedition_mod",
	"gareth-tectonic_faultline_mod",
	"gareth-living_canvas_mod",
	"gareth-abyssal_trench_mod",
	"gareth-diagonal_map_mod",
	"gareth-minecraft_map_mod",
	"gareth-xp_bliss_map_mod"
]

static func is_mod_active_for_run(mod_key: String) -> bool:
	if mod_key in CORE_MODS:
		return true

	var ssm = Engine.get_main_loop().root.get_node_or_null("/root/SaveSlotManager")
	if ssm and ssm.has_method("is_mod_active_for_run"):
		return ssm.is_mod_active_for_run(mod_key)

	var cfg_path := "user://gareth_mods_config.json"
	if FileAccess.file_exists(cfg_path):
		var f := FileAccess.open(cfg_path, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary and parsed.has("mods"):
				return bool(parsed["mods"].get(mod_key, true))
	return true

static func get_all_installed_mods() -> Array[Dictionary]:
	return get_all_mods()

static func _load_submod_manifest(mod_id: String, parent_dir: String) -> Dictionary:
	var candidates: Array[String] = []
	if not parent_dir.is_empty():
		candidates.append("res://mods-unpacked/%s/submods/%s/_submod_manifest.json" % [parent_dir, mod_id])
	candidates.append("res://mods-unpacked/%s/_submod_manifest.json" % mod_id)
	candidates.append("res://mods-unpacked/%s/manifest.json" % mod_id)
	for path in candidates:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var parsed = JSON.parse_string(f.get_as_text())
				if parsed is Dictionary:
					return parsed
	return {}

static func get_all_mods() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var mod_dict: Dictionary = {}

	var mls = Engine.get_main_loop().root.get_node_or_null("/root/ModLoaderStore")
	if mls and ("mod_data" in mls) and mls.mod_data is Dictionary and mls.mod_data.size() > 0:
		mod_dict = mls.mod_data
	elif ModLoader and ("mod_data" in ModLoader) and ModLoader.mod_data is Dictionary and ModLoader.mod_data.size() > 0:
		mod_dict = ModLoader.mod_data

	if mod_dict.size() > 0:
		# Detect AIO wrapper IDs that already have their individual submods registered in mod_dict
		var aio_wrappers_with_submods: Dictionary = {}
		for k in mod_dict.keys():
			var d = mod_dict[k]
			if d and ("dir_name" in d):
				var dn: String = str(d.dir_name)
				if dn != str(k) and dn.ends_with("_aio"):
					aio_wrappers_with_submods[dn] = true

		var seen_ids: Dictionary = {}
		for mod_id in mod_dict.keys():
			var id_str: String = str(mod_id)
			if seen_ids.has(id_str):
				continue
			# Skip AIO wrapper entry if its real individual submods are listed
			if aio_wrappers_with_submods.has(id_str):
				continue
			seen_ids[id_str] = true

			var data = mod_dict[mod_id]
			if not data or not ("manifest" in data) or not data.manifest:
				continue
			var active: bool = data.is_active if "is_active" in data else true
			var parent_dir: String = str(data.dir_name) if ("dir_name" in data) else ""
			if not parent_dir.is_empty() and parent_dir != id_str:
				var sub_manifest := _load_submod_manifest(id_str, parent_dir)
				if sub_manifest.size() > 0:
					list.append(_dict_from_manifest(id_str, sub_manifest, active))
					continue
			list.append(_dict_from_manifest(id_str, data.manifest, active))
		return list

	var dir := DirAccess.open("res://mods-unpacked")
	if dir:
		dir.list_dir_begin()
		var folder := dir.get_next()
		while folder != "":
			if dir.current_is_dir() and not folder.begins_with("."):
				var mpath := "res://mods-unpacked/%s/manifest.json" % folder
				if FileAccess.file_exists(mpath):
					var f := FileAccess.open(mpath, FileAccess.READ)
					if f:
						var parsed = JSON.parse_string(f.get_as_text())
						if parsed is Dictionary:
							list.append(_dict_from_manifest(folder, parsed, true))
			folder = dir.get_next()

	return list

static func _get_m_field(m, key: String, fallback = null):
	if m is Dictionary:
		return m.get(key, fallback)
	if key in m:
		return m.get(key)
	return fallback

static func _dict_from_manifest(mod_id: String, m, active: bool) -> Dictionary:
	var display_name: String = _format_display_name(m, mod_id)
	var desc: String = str(_get_m_field(m, "description", ""))
	var author: String = ""
	var raw_authors = _get_m_field(m, "authors", null)
	if raw_authors and raw_authors.size() > 0:
		author = str(raw_authors[0])
	else:
		var extra = _get_m_field(m, "extra", null)
		if extra:
			var godot_extra = _get_m_field(extra, "godot", null)
			if godot_extra:
				var g_authors = _get_m_field(godot_extra, "authors", null)
				if g_authors and g_authors.size() > 0:
					author = str(g_authors[0])
	if author.is_empty():
		var ns: String = str(_get_m_field(m, "namespace", "")).to_lower()
		if ns == "gareth" or mod_id.begins_with("gareth-"):
			author = "Gareth White"
		elif ns == "der_floh" or mod_id.begins_with("der_floh-"):
			author = "Der-Floh"
		elif ns == "nanobotz" or mod_id.to_lower().begins_with("nanobotz-"):
			author = "NanobotZ"
		else:
			author = "Community"
	var version: String = str(_get_m_field(m, "version_number", "1.0.0"))
	var cat: String = _determine_category(m, mod_id)
	var is_core: bool = (mod_id in CORE_MODS)

	return {
		"id": mod_id,
		"key": mod_id,
		"name": display_name,
		"description": desc,
		"author": author,
		"version": version,
		"category": cat,
		"is_active": active,
		"is_core": is_core
	}

static func _determine_category(m, mod_id: String) -> String:
	var id: String = (str(_get_m_field(m, "name", "")) + " " + mod_id).to_lower()
	if "map" in id or "trench" in id or "faultline" in id or "canvas" in id or "expedition" in id or "diagonal" in id or "seismic" in id or "layer_shift" in id or "minecraft" in id or "bliss" in id:
		return "Custom Maps & Strata"
	if "class" in id or "profession" in id or "jedi" in id or "knight" in id or "sinclairity" in id or "chrono" in id or "debt" in id or "dreadnought" in id or "void_siphon" in id or "fracker" in id or "martial" in id or "bouncing" in id or "thomas" in id:
		return "Classes & Professions"
	if "weapon_workers" in id or "employee" in id or "collector" in id or "drone" in id or "vacuum" in id or "hoover" in id or "industrial_automation" in id:
		return "Employees & Automation"
	if "weapon" in id or "bomb" in id or "laser" in id or "nuke" in id or "turret" in id or "mortar" in id or "grenade" in id or "arsenal" in id or "tank" in id or "strike" in id or "drill" in id or "raygun" in id or "beyond_onyx" in id or "frenzy" in id:
		return "Weapons & Arsenal"
	if "hardware" in id or "visual_overhaul" in id or "limit" in id or "performance" in id or "booster" in id or "holes" in id or "controller" in id or "language" in id:
		return "Performance & System"
	if "speed" in id or "inventory" in id or "save" in id or "leaderboard" in id or "multisave" in id or "settings" in id or "scrap" in id or "delivery" in id or "ladder" in id or "reach" in id or "platform" in id or "deposit" in id or "manager" in id:
		return "Quality of Life"
	if "spirit" in id or "variance" in id or "upgrade" in id or "passive" in id or "order" in id or "beacon" in id or "transmutation" in id or "multiplier" in id or "roguelite" in id:
		return "Progression & Upgrades"
	return "Community Add-Ons"

static func _format_display_name(m, mod_id: String) -> String:
	var extra = _get_m_field(m, "extra", null)
	if extra:
		var godot_extra = _get_m_field(extra, "godot", null)
		if godot_extra:
			var dn = _get_m_field(godot_extra, "display_name", null)
			if dn != null and not str(dn).is_empty():
				return str(dn)
	var raw_name: String = str(_get_m_field(m, "name", mod_id))
	var raw: String = raw_name.replace("_mod", "").replace("mod_", "").replace("-", " ").replace("_", " ")
	return raw.capitalize()
