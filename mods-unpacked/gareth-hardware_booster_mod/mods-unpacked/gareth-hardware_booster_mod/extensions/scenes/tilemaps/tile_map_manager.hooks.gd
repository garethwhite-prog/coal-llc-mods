extends Object

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")

func damageTileCoords(chain: ModLoaderHookChain, global_posi: Vector2i, damage: float) -> void:
	var tm = chain.reference_object
	if not is_instance_valid(tm):
		return
	var chunk_id: Vector2i = tm.get_chunk_id(global_posi)
	if not ("chunks_created" in tm) or not tm.chunks_created.has(chunk_id):
		return
	chain.execute_next([global_posi, float(damage)])

func load_chunks(chain: ModLoaderHookChain) -> void:
	var tm = chain.reference_object
	if not is_instance_valid(tm):
		chain.execute_next([])
		return
	if ENGINE.should_run_load_chunks():
		chain.execute_next([])
		ENGINE.schedule_predictive_pregen(tm)
	else:
		if not tm.chunk_load_queue.is_empty():
			tm.load_next_unloaded_chunk()
			if not tm.chunk_load_queue.is_empty():
				tm.load_next_unloaded_chunk()
		tm.change_next_chunk_state()

func apply_tile_effects(chain: ModLoaderHookChain) -> void:
	var tm = chain.reference_object as TileMapManager
	if not is_instance_valid(tm):
		chain.execute_next([])
		return
	ENGINE.apply_tile_effects_fast(tm)

func on_BombExplode(chain: ModLoaderHookChain, global_pos: Vector2, radius: float, damage: float) -> void:
	var tm = chain.reference_object as TileMapManager
	if not is_instance_valid(tm) or radius <= ENGINE.MEGA_BOMB_RADIUS_THRESHOLD:
		chain.execute_next([global_pos, radius, damage])
		return
	ENGINE.queue_mega_bomb(tm, global_pos, radius, damage)
