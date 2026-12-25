extends Object

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")

func generate_chunk(chain: ModLoaderHookChain, noise: Noise) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk) or not is_instance_valid(noise):
		chain.execute_next([noise])
		return
	ENGINE.generate_chunk_fast(chunk, noise)

func wet_tile_idx(chain: ModLoaderHookChain, idx: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx])
		return
	ENGINE.wet_tile_fast(chunk, idx)

func remove_wet_tile_idx(chain: ModLoaderHookChain, idx: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx])
		return
	ENGINE.remove_wet_tile_fast(chunk, idx)

func poison_tile_idx(chain: ModLoaderHookChain, idx: int, damage: float, ticks: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx, damage, ticks])
		return
	ENGINE.poison_tile_fast(chunk, idx, damage, ticks)

func remove_poison_tile_idx(chain: ModLoaderHookChain, idx: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx])
		return
	ENGINE.remove_poison_tile_fast(chunk, idx)

func burn_tile_idx(chain: ModLoaderHookChain, idx: int, damage: float, ticks: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx, damage, ticks])
		return
	ENGINE.burn_tile_fast(chunk, idx, damage, ticks)

func remove_burn_tile_idx(chain: ModLoaderHookChain, idx: int) -> void:
	var chunk = chain.reference_object as TileMapChunk
	if not is_instance_valid(chunk):
		chain.execute_next([idx])
		return
	ENGINE.remove_burn_tile_fast(chunk, idx)

func change_state(chain: ModLoaderHookChain, target_state: TileMapChunk.States) -> void:
	chain.execute_next([target_state])
	var chunk = chain.reference_object as TileMapChunk
	if is_instance_valid(chunk):
		ENGINE.sync_overlay_visibility(chunk)
