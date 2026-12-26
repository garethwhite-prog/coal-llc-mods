extends RefCounted

const LEVEL_ID: int = 107
const PREVIEW_PATH: String = "res://mods-unpacked/gareth-xp_bliss_map_mod/assets/xp_bliss_preview.jpg"

static func is_bliss_level() -> bool:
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
		custom_level.level_name = "Windows XP Bliss"
		custom_level.level = LEVEL_ID
		custom_level.mining_scene_path = "res://scenes/Stages/MineRegion.tscn"
		custom_level.level_description = "The iconic rolling green hills, azure sky, and puffy cumulus clouds sculpted directly into the mine strata!\nStarter-friendly colourful layers packed with sapphire & emerald veins."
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
		var hill_y: int = int(34.0 + 9.0 * sin(float(x) * 0.075))
		for y in range(64):
			if y < hill_y:
				fallback.set_pixel(x, y, Color(0.22, 0.56, 0.96))
			else:
				fallback.set_pixel(x, y, Color(0.32, 0.74, 0.22))
	return ImageTexture.create_from_image(fallback)

static func compute_stratum(pos: Vector2i) -> int:
	# Sky Code Contract: y <= 0 MUST return -2
	if pos.y <= 0:
		return -2

	var fx: float = float(pos.x)
	var fy: float = float(pos.y)

	# Sweeping iconic Bliss rolling hill contour
	var hill_y: float = 34.0 + 11.0 * sin(fx * 0.042 + 0.5) + 4.0 * cos(fx * 0.095)

	if fy < hill_y:
		# Azure sky zone (BASIC_ICE = lvl 6) with fluffy white cumulus cloud pockets (BASIC_STONE = lvl 3)
		var cx: float = fposmod(fx + 56.0, 52.0) - 26.0
		var cy1: float = fy - (13.0 + 3.5 * sin(fx * 0.025))
		var cy2: float = fy - (18.0 + 2.5 * cos(fx * 0.035))
		var in_cloud: bool = ((cx * cx) / 115.0 + (cy1 * cy1) / 22.0) < 1.0 or (((cx - 8.0) * (cx - 8.0)) / 72.0 + (cy2 * cy2) / 16.0) < 1.0
		if in_cloud:
			return 3 # Bright pale white-grey cumulus clouds
		return 6 # Vivid cerulean azure sky (BASIC_ICE)
	elif fy < hill_y + 24.0:
		# Sunlit rolling emerald-green meadow hill band (BASIC_GREEN = lvl 13)
		return 13
	else:
		# Rich earth & crystalline strata beneath the green meadow
		var below: float = fy - (hill_y + 24.0)
		if below < 18.0:
			return 0 # Warm soil/clay beneath the grass roots
		elif below < 42.0:
			return 3 # Stone
		elif below < 70.0:
			return 9 # Deep magma
		else:
			return clampi(12 + int((below - 70.0) / 28.0), 12, 19)

static func scale_damage_for_pos(gpos: Vector2i, damage: float) -> float:
	# Normalize health of high-tier decorative sky (lvl 6, 10k HP) & green hill (lvl 13, 1B HP) so Day 1 pickaxes mine smoothly
	var lvl: int = compute_stratum(gpos)
	if gpos.y > 0 and gpos.y <= 78:
		if lvl == 13:
			return damage * 10000000.0
		elif lvl == 6:
			return damage * 100.0
		elif lvl == 3:
			return damage * 10.0
	return damage
