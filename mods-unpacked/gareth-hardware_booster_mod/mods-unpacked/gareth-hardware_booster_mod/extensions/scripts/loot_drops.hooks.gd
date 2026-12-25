extends Object

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")

func _process(chain: ModLoaderHookChain, delta: float) -> void:
	if ENGINE.should_run_loot_freeze():
		chain.execute_next([delta])

func on_drop_loot(chain: ModLoaderHookChain, pos: Vector2, itemResPath: String, count: float, dropped_by_player: bool = false) -> void:
	var mgr = chain.reference_object as LootDropsManager
	if not is_instance_valid(mgr):
		chain.execute_next([pos, itemResPath, count, dropped_by_player])
		return
	ENGINE.on_drop_loot_fast(mgr, pos, itemResPath, count, dropped_by_player)
