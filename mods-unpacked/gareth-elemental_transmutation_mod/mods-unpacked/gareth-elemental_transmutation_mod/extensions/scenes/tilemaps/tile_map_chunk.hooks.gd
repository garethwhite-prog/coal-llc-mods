extends Object

static var _in_transmutation_blast: bool = false


func destroy_tile(chain: ModLoaderHookChain, idx: int, tile_properties: Dictionary) -> void:
	var chunk := chain.reference_object as TileMapChunk
	var had_poison: bool = chunk.poison_tiles.has(idx)
	var had_burn: bool = chunk.burn_tiles.has(idx)

	chain.execute_next([idx, tile_properties])

	if not had_poison and not had_burn:
		return

	var tile_hp: float = maxf(100.0, float(tile_properties.get("max_health", 100.0)))

	if had_burn:
		if Gvars:
			Gvars.CashCount += maxf(10.0, sqrt(tile_hp) * 2.0)
		if not _in_transmutation_blast:
			_in_transmutation_blast = true
			var origin := chunk.array_to_global_pos(idx)
			var world_pos := Vector2(origin.x * 16.0, origin.y * 16.0)
			Bus.BombExplode.emit(world_pos, 2.0, maxf(30.0, tile_hp * 0.35))
			_in_transmutation_blast = false

	if had_poison:
		if Gvars:
			Gvars.CashCount += maxf(5.0, sqrt(tile_hp))
