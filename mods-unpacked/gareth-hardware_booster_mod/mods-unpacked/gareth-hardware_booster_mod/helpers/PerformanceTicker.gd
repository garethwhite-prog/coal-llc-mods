extends Node

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")
const MOD_DIR := "gareth-hardware_booster_mod"

var _elapsed: float = 0.0
var _frame_count: int = 0
var _worst_frame_ms: float = 0.0
var _spike_log_cooldown: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ENGINE.init_high_ram_cache()

func _physics_process(_delta: float) -> void:
	ENGINE.process_mega_bombs()

func _process(delta: float) -> void:
	if not Game or not ("current_node" in Game) or not is_instance_valid(Game.current_node):
		return
	if not (Game.current_node is MineRegion):
		return

	var frame_ms: float = delta * 1000.0
	_elapsed += delta
	_frame_count += 1
	if frame_ms > _worst_frame_ms:
		_worst_frame_ms = frame_ms

	if _spike_log_cooldown > 0.0:
		_spike_log_cooldown -= delta

	# Rate-limited hitch diagnostic (max once per 15s, only if frame > 50ms)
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

	# Compact 30-second telemetry summary for empirical tuning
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
