class_name VisualOverhaulConfig
extends RefCounted

const CONFIG_PATH := "user://visual_overhaul_config.json"

const PRESET_ULTRA: int = 0
const PRESET_HIGH: int = 1
const PRESET_CRISP_HD: int = 2
const PRESET_VANILLA_OFF: int = 3

const FPS_OPTIONS: Array = [
	{"label": "Unlimited (Max GPU Refresh)", "value": 0},
	{"label": "240 FPS", "value": 240},
	{"label": "165 FPS", "value": 165},
	{"label": "144 FPS (Recommended)", "value": 144},
	{"label": "120 FPS", "value": 120},
	{"label": "60 FPS (Vanilla Cap)", "value": 60}
]

static var _loaded: bool = false
static var active_controller: Node = null

static var preset: int = PRESET_ULTRA
static var bloom_intensity: float = 0.72
static var atmosphere_strength: float = 0.68
static var vignette_strength: float = 0.36
static var saturation: float = 1.15
static var contrast: float = 1.07
static var headlamp_enabled: bool = true
static var headlamp_energy: float = 1.10
static var particles_enabled: bool = true
static var shockwaves_enabled: bool = true
static var sharp_pixel_aa: bool = true
static var fps_cap: int = 144
static var vsync: bool = false

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		apply_preset(PRESET_ULTRA, false)
		save_config()
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	preset = clampi(int(parsed.get("preset", PRESET_ULTRA)), 0, 3)
	bloom_intensity = clampf(float(parsed.get("bloom_intensity", 0.72)), 0.0, 1.5)
	atmosphere_strength = clampf(float(parsed.get("atmosphere_strength", 0.68)), 0.0, 1.0)
	vignette_strength = clampf(float(parsed.get("vignette_strength", 0.36)), 0.0, 1.0)
	saturation = clampf(float(parsed.get("saturation", 1.15)), 0.7, 1.5)
	contrast = clampf(float(parsed.get("contrast", 1.07)), 0.8, 1.4)
	headlamp_enabled = bool(parsed.get("headlamp_enabled", true))
	headlamp_energy = clampf(float(parsed.get("headlamp_energy", 1.10)), 0.0, 2.0)
	particles_enabled = bool(parsed.get("particles_enabled", true))
	shockwaves_enabled = bool(parsed.get("shockwaves_enabled", true))
	sharp_pixel_aa = bool(parsed.get("sharp_pixel_aa", true))
	fps_cap = maxi(0, int(parsed.get("fps_cap", 144)))
	vsync = bool(parsed.get("vsync", false))

static func save_config() -> void:
	var data := {
		"preset": preset,
		"bloom_intensity": bloom_intensity,
		"atmosphere_strength": atmosphere_strength,
		"vignette_strength": vignette_strength,
		"saturation": saturation,
		"contrast": contrast,
		"headlamp_enabled": headlamp_enabled,
		"headlamp_energy": headlamp_energy,
		"particles_enabled": particles_enabled,
		"shockwaves_enabled": shockwaves_enabled,
		"sharp_pixel_aa": sharp_pixel_aa,
		"fps_cap": fps_cap,
		"vsync": vsync
	}
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

static func apply_preset(new_preset: int, notify: bool = true) -> void:
	preset = clampi(new_preset, 0, 3)
	match preset:
		PRESET_ULTRA:
			bloom_intensity = 0.72
			atmosphere_strength = 0.68
			vignette_strength = 0.36
			saturation = 1.15
			contrast = 1.07
			headlamp_enabled = true
			headlamp_energy = 1.10
			particles_enabled = true
			shockwaves_enabled = true
			sharp_pixel_aa = true
			if fps_cap == 60:
				fps_cap = 144
		PRESET_HIGH:
			bloom_intensity = 0.50
			atmosphere_strength = 0.48
			vignette_strength = 0.24
			saturation = 1.10
			contrast = 1.05
			headlamp_enabled = true
			headlamp_energy = 0.90
			particles_enabled = true
			shockwaves_enabled = true
			sharp_pixel_aa = true
			if fps_cap == 60:
				fps_cap = 120
		PRESET_CRISP_HD:
			bloom_intensity = 0.32
			atmosphere_strength = 0.18
			vignette_strength = 0.08
			saturation = 1.14
			contrast = 1.06
			headlamp_enabled = true
			headlamp_energy = 0.70
			particles_enabled = true
			shockwaves_enabled = true
			sharp_pixel_aa = true
		PRESET_VANILLA_OFF:
			bloom_intensity = 0.0
			atmosphere_strength = 0.0
			vignette_strength = 0.0
			saturation = 1.0
			contrast = 1.0
			headlamp_enabled = false
			headlamp_energy = 0.0
			particles_enabled = false
			shockwaves_enabled = false
			sharp_pixel_aa = false
			fps_cap = 60
	save_config()
	if notify:
		notify_controller()

static func notify_controller() -> void:
	if is_instance_valid(active_controller) and active_controller.has_method("apply_settings"):
		active_controller.apply_settings()

static func get_fps_index() -> int:
	ensure_loaded()
	for i in range(FPS_OPTIONS.size()):
		if int(FPS_OPTIONS[i]["value"]) == fps_cap:
			return i
	return 3
