class_name ControllerConfig
extends RefCounted

const CONFIG_PATH := "user://controller_support_config.json"

const GLYPH_XBOX: int = 0
const GLYPH_PLAYSTATION: int = 1
const GLYPH_STEAMDECK: int = 2

static var _loaded: bool = false
static var enabled: bool = true
static var aim_assist: bool = true
static var show_prompts: bool = true
static var deadzone: float = 0.16
static var cursor_speed: float = 780.0
static var aim_reach_scale: float = 0.85
static var glyph_style: int = GLYPH_XBOX

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		save_config()
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	enabled = bool(parsed.get("enabled", true))
	aim_assist = bool(parsed.get("aim_assist", true))
	show_prompts = bool(parsed.get("show_prompts", true))
	deadzone = clampf(float(parsed.get("deadzone", 0.16)), 0.05, 0.40)
	cursor_speed = clampf(float(parsed.get("cursor_speed", 780.0)), 250.0, 1600.0)
	aim_reach_scale = clampf(float(parsed.get("aim_reach_scale", 0.85)), 0.35, 1.35)
	glyph_style = clampi(int(parsed.get("glyph_style", GLYPH_XBOX)), 0, 2)

static func save_config() -> void:
	var data := {
		"enabled": enabled,
		"aim_assist": aim_assist,
		"show_prompts": show_prompts,
		"deadzone": deadzone,
		"cursor_speed": cursor_speed,
		"aim_reach_scale": aim_reach_scale,
		"glyph_style": glyph_style
	}
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

static func get_glyph(btn: String) -> String:
	match glyph_style:
		GLYPH_PLAYSTATION:
			match btn:
				"A": return "Cross"
				"B": return "Circle"
				"X": return "Square"
				"Y": return "Triangle"
				"LB": return "L1"
				"RB": return "R1"
				"LT": return "L2"
				"RT": return "R2"
		GLYPH_STEAMDECK:
			match btn:
				"LB": return "L1"
				"RB": return "R1"
				"LT": return "L2"
				"RT": return "R2"
	return btn
