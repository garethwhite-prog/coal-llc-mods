extends Node

const MOD_DIR := "gareth-hardware_booster_mod"
const CHUNK_SCRIPT_PATH := "res://scenes/tilemaps/tile_map_chunk.gd"

func _init() -> void:
	var unpacked_dir: String = ModLoaderMod.get_unpacked_dir().path_join(MOD_DIR)
	var ext_dir: String = unpacked_dir.path_join("extensions")

	ModLoaderMod.install_script_hooks(
		CHUNK_SCRIPT_PATH,
		ext_dir.path_join("scenes/tilemaps/tile_map_chunk.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/tilemaps/tile_map_manager.gd",
		ext_dir.path_join("scenes/tilemaps/tile_map_manager.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/loot_drops.gd",
		ext_dir.path_join("scripts/loot_drops.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/ItemPickup2.gd",
		ext_dir.path_join("scripts/ItemPickup2.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/LootCollectorUFO.gd",
		ext_dir.path_join("scripts/LootCollectorUFO.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/AutoMiners/multi_miner.gd",
		ext_dir.path_join("scenes/AutoMiners/multi_miner.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/Bullet.gd",
		ext_dir.path_join("scripts/Bullet.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/StateMachine/Player2/player_2.gd",
		ext_dir.path_join("scripts/StateMachine/Player2/player_2.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/NPCs/quest_point.gd",
		ext_dir.path_join("scenes/NPCs/quest_point.hooks.gd")
	)
	ModLoaderLog.info("Hardware Booster v2.2.0: Engine hooks installed.", MOD_DIR)

func _ready() -> void:
	_prioritize_chunk_generator_hook()
	var ticker_script = load("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceTicker.gd")
	if ticker_script:
		var ticker := Node.new()
		ticker.name = "HardwareBoosterTicker"
		ticker.set_script(ticker_script)
		get_tree().root.call_deferred("add_child", ticker)
	var thread_count: int = OS.get_processor_count()
	var mem_mb: int = int(int(OS.get_memory_info().get("physical", 0)) / (1024 * 1024))
	ModLoaderLog.info("Hardware Booster v2.2.0 online (%d logical CPU threads, %d MB RAM — High-RAM cache active)." % [thread_count, mem_mb], MOD_DIR)

func _prioritize_chunk_generator_hook() -> void:
	var mls = get_node_or_null("/root/ModLoaderStore")
	if not mls or not ("modding_hooks" in mls) or not (mls.modding_hooks is Dictionary):
		return
	var hook_hash: int = hash(CHUNK_SCRIPT_PATH + "generate_chunk")
	if not mls.modding_hooks.has(hook_hash):
		return
	var hooks: Array = mls.modding_hooks[hook_hash]
	for i in range(hooks.size()):
		var cb: Callable = hooks[i]
		var obj = cb.get_object()
		if obj and obj.get_script() and str(obj.get_script().resource_path).find(MOD_DIR) != -1:
			if i > 0:
				hooks.remove_at(i)
				hooks.push_front(cb)
			break
