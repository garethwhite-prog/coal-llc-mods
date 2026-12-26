extends RefCounted

const LEVEL_ID: int = 106
const PREVIEW_PATH: String = "res://mods-unpacked/gareth-minecraft_map_mod/assets/voxel_overworld_preview.jpg"

static func is_minecraft_level() -> bool:
	if Gvars:
		if "level" in Gvars and Gvars.level == LEVEL_ID:
			return true
		if "chosen_level" in Gvars and Gvars.chosen_level == LEVEL_ID:
			return true
	return false

static func ensure_level_registered() -> void:
	if not Gvars or not ("level_manager" in Gvars) or not Gvars.level_manager:
		return
	var lvl_mgr = Gvars.level_manager
	if "all_levels" in lvl_mgr and not lvl_mgr.all_levels.has(LEVEL_ID):
		var custom_level = GameLevel.new()
		custom_level.level_name = "Voxel Overworld"
		custom_level.level = LEVEL_ID
		custom_level.mining_scene_path = "res://scenes/Stages/MineRegion.tscn"
		custom_level.level_description = "Minecraft-inspired blocky dirt, stone, deepslate, and magma strata.\nCarved subterranean caves and rich ore veins await below!"
		custom_level.level_difficulty = GameLevel.Difficulty.REGULAR
		custom_level.level_image = _load_preview()
		lvl_mgr.all_levels[LEVEL_ID] = {
			"level": custom_level,
			"is_unlocked": true
		}
	if "level_info" in Gvars and Gvars.level_info is Dictionary:
		if not Gvars.level_info.has(LEVEL_ID):
			Gvars.level_info[LEVEL_ID] = {
				"high_score": 0,
				"best_time": 0.0
			}

static func _load_preview() -> ImageTexture:
	if FileAccess.file_exists(PREVIEW_PATH):
		var bytes = FileAccess.get_file_as_bytes(PREVIEW_PATH)
		if bytes and bytes.size() > 0:
			var img = Image.new()
			if img.load_jpg_from_buffer(bytes) == OK:
				return ImageTexture.create_from_image(img)
	var fallback = Image.create(96, 64, false, Image.FORMAT_RGBA8)
	for x in range(96):
		for y in range(64):
			if y < 14:
				fallback.set_pixel(x, y, Color(0.45, 0.76, 0.98))
			elif y < 18:
				fallback.set_pixel(x, y, Color(0.28, 0.72, 0.24))
			elif y < 28:
				fallback.set_pixel(x, y, Color(0.48, 0.31, 0.18))
			elif y < 50:
				fallback.set_pixel(x, y, Color(0.46, 0.48, 0.50))
			else:
				fallback.set_pixel(x, y, Color(0.18, 0.19, 0.22))
	return ImageTexture.create_from_image(fallback)

static func compute_stratum(pos: Vector2i) -> int:
	# Sky Code Contract: y <= 0 MUST return -2
	if pos.y <= 0:
		return -2
	# Stepped blocky Minecraft-style horizontal strata transitions
	var bx: int = int(floor(float(pos.x) / 6.0))
	var step_offset: int = ((bx * 37 + 13) % 5) - 2
	var depth: int = pos.y + step_offset
	if depth <= 11:
		return 0 # Overworld Dirt / Topsoil (BASIC_CLAY)
	elif depth <= 40:
		return 3 # Classic Grey Stone (BASIC_STONE — Coal, Copper, Iron)
	elif depth <= 68:
		return 6 # Deep Crystal / Diamond Cavern (BASIC_ICE)
	elif depth <= 98:
		return 9 # Glowing Magma / Lava Pockets (BASIC_FIRE)
	elif depth <= 128:
		return 12 # Deepslate / Obsidian (BASIC_DARK)
	else:
		return clampi(13 + int((depth - 128) / 26), 13, 19)

static func carve_voxel_caves(chunk) -> void:
	if not is_instance_valid(chunk):
		return
	if not ("tile_data" in chunk) or not (chunk.tile_data is Array):
		return
	if not chunk.has_method("array_to_global_pos") or not chunk.has_method("set_cell"):
		return
	var td: Array = chunk.tile_data
	for idx in range(td.size()):
		if td[idx] == null:
			continue
		var gpos: Vector2i = Vector2i(chunk.array_to_global_pos(idx))
		# Keep the top dirt/surface intact so players spawn safely
		if gpos.y < 14:
			continue
		# Quantized 2x2 blocky cave chambers & meandering mineshaft tunnels
		var qx: float = floor(float(gpos.x) / 2.0)
		var qy: float = floor(float(gpos.y) / 2.0)
		var wave1: float = sin(qx * 0.22 + qy * 0.14) + cos(qx * 0.11 - qy * 0.27)
		var tunnel: float = absf(sin(qy * 0.19) * 10.0 + sin(qx * 0.08) * 4.0)
		if wave1 > 1.52 or (gpos.y > 22 and tunnel < 0.42 and absf(sin(qx * 0.05 + qy * 0.07)) > 0.72):
			td[idx] = null
			if chunk.has_method("array_to_local_pos"):
				chunk.set_cell(chunk.array_to_local_pos(idx), -1)
