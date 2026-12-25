extends Node

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")
const MOD_DIR := "gareth-hardware_booster_mod"

var _elapsed: float = 0.0
var _frame_count: int = 0
var _worst_frame_ms: float = 0.0
var _spike_log_cooldown: float = 0.0

var _hud_layer: CanvasLayer = null
var _hud_panel: PanelContainer = null
var _hud_label: Label = null
var _hud_visible: bool = false
var _hud_refresh_timer: float = 0.0
var _hint_shown: bool = false
var _hint_timer: float = 0.0
var _smooth_ms: float = 6.9

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ENGINE.init_high_ram_cache()
	_build_telemetry_hud()

func _build_telemetry_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "Coal20EngineTelemetryHUD"
	_hud_layer.layer = 95
	add_child(_hud_layer)

	_hud_panel = PanelContainer.new()
	_hud_panel.visible = false
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.position = Vector2(14.0, 96.0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.13, 0.90)
	sb.border_color = Color(0.95, 0.78, 0.34, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	_hud_panel.add_theme_stylebox_override("panel", sb)

	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 11)
	_hud_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.68, 1.0))
	_hud_panel.add_child(_hud_label)
	_hud_layer.add_child(_hud_panel)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo and ek.keycode == KEY_F3:
			_hud_visible = not _hud_visible
			_hint_timer = 0.0
			if is_instance_valid(_hud_panel):
				_hud_panel.modulate.a = 1.0
				_hud_panel.visible = _hud_visible
			if _hud_visible:
				_refresh_hud_text()

func _physics_process(_delta: float) -> void:
	ENGINE.process_mega_bombs()

func _process(delta: float) -> void:
	if not Game or not ("current_node" in Game) or not is_instance_valid(Game.current_node):
		return
	var in_mine: bool = Game.current_node is MineRegion
	if not in_mine:
		if is_instance_valid(_hud_panel) and not _hud_visible:
			_hud_panel.visible = false
		return

	# Subtle 3.5s one-time "[F3] Engine Telemetry" hint on first mine entry
	if not _hint_shown and not _hud_visible:
		_hint_shown = true
		_hint_timer = 3.6
		_hud_panel.modulate.a = 1.0
		_hud_panel.visible = true
		_hud_label.text = "⚡ COAL LLC 2.0 ENGINE ACTIVE  •  Press [F3] for Live 144 FPS & 32GB RAM Cache Telemetry"

	if _hint_timer > 0.0 and not _hud_visible:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hud_panel.visible = false
		elif _hint_timer < 0.7:
			_hud_panel.modulate.a = _hint_timer / 0.7

	var frame_ms: float = delta * 1000.0
	_smooth_ms = lerpf(_smooth_ms, frame_ms, minf(1.0, delta * 8.0))
	_elapsed += delta
	_frame_count += 1
	if frame_ms > _worst_frame_ms:
		_worst_frame_ms = frame_ms

	# Adaptive Frame-Time Governor flag exposed to heavy particle spawners
	if Gvars:
		Gvars.set_meta("engine_frame_governor_trim", _smooth_ms > 11.2)

	if _hud_visible:
		_hud_refresh_timer += delta
		if _hud_refresh_timer >= 0.25:
			_hud_refresh_timer = 0.0
			_refresh_hud_text()

	if _spike_log_cooldown > 0.0:
		_spike_log_cooldown -= delta

	if frame_ms > 50.0 and _spike_log_cooldown <= 0.0:
		_spike_log_cooldown = 15.0
		var tm = Game.current_node.get_node_or_null("TileMapManager")
		var c_count: int = tm.chunks_created.size() if (is_instance_valid(tm) and ("chunks_created" in tm)) else 0
		var b_count: int = get_tree().get_nodes_in_group("bullets").size()
		var t: Dictionary = ENGINE.get_telemetry_dict()
		ModLoaderLog.info(
			"[PerfSpike] %.1fms | Chunks=%d | LiveLoot=%d | Bullets=%d | RAMCache=%d (hits=%d) | MegaBombs=%d" % [
				frame_ms, c_count, int(Gvars.live_loot_count), b_count,
				int(t["pregen_cached"]), int(t["cache_hits"]), int(t["mega_bombs"])
			],
			MOD_DIR
		)

	if _elapsed >= 30.0 and _frame_count > 0:
		var avg_fps: float = float(_frame_count) / _elapsed
		var tm = Game.current_node.get_node_or_null("TileMapManager")
		var c_count: int = tm.chunks_created.size() if (is_instance_valid(tm) and ("chunks_created" in tm)) else 0
		var b_count: int = get_tree().get_nodes_in_group("bullets").size()
		var t: Dictionary = ENGINE.get_telemetry_dict()
		ModLoaderLog.info(
			"[PerfTelemetry] AvgFPS=%.1f Worst=%.1fms | RAM=%dMB/%dMB Pinned=%d | Chunks=%d RAMCache=%d (H:%d/M:%d) | LiveLoot=%d | Bullets=%d" % [
				avg_fps, _worst_frame_ms, int(t["ram_used_mb"]), int(t["phys_ram_mb"]), int(t["pinned_res"]),
				c_count, int(t["pregen_cached"]), int(t["cache_hits"]), int(t["cache_misses"]),
				int(Gvars.live_loot_count), b_count
			],
			MOD_DIR
		)
		_elapsed = 0.0
		_frame_count = 0
		_worst_frame_ms = 0.0

func _refresh_hud_text() -> void:
	if not is_instance_valid(_hud_label):
		return
	var fps: int = Engine.get_frames_per_second()
	var t: Dictionary = ENGINE.get_telemetry_dict()
	var hits: int = int(t["cache_hits"])
	var misses: int = int(t["cache_misses"])
	var hit_pct: int = int(round(100.0 * float(hits) / float(maxi(1, hits + misses)))) if (hits + misses) > 0 else 100
	var c_count: int = 0
	if Game and is_instance_valid(Game.current_node):
		var tm = Game.current_node.get_node_or_null("TileMapManager")
		if is_instance_valid(tm) and ("chunks_created" in tm):
			c_count = tm.chunks_created.size()
	var ind_rate: float = float(Gvars.get_meta("industrial_cash_per_sec")) if (Gvars and Gvars.has_meta("industrial_cash_per_sec")) else 0.0
	var relics: int = int(Gvars.get_meta("active_relic_count")) if (Gvars and Gvars.has_meta("active_relic_count")) else 0
	var ind_str: String = "  •  Smelter +%.0fg/s" % ind_rate if ind_rate > 0.5 else ""
	var rel_str: String = "  •  Relics %d" % relics if relics > 0 else ""
	_hud_label.text = "⚡ %d FPS (%.1fms)  •  RAM %dMB (Cache %d%%)  •  Chunks %d  •  Loot %d%s%s  [F3]" % [
		fps, _smooth_ms, int(t["ram_used_mb"]), hit_pct, c_count, int(Gvars.live_loot_count) if Gvars else 0, ind_str, rel_str
	]
