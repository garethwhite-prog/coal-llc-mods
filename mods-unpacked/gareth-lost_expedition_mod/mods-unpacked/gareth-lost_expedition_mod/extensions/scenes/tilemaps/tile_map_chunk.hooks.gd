extends Object

const HELPER_SCRIPT := preload("res://mods-unpacked/gareth-lost_expedition_mod/helpers/LostExpeditionHelper.gd")
static var _helper_inst: Object = null

func lvl_from_global_pos(chain: ModLoaderHookChain, pos: Vector2i) -> int:
	if Gvars and int(Gvars.level) == 101:
		if _helper_inst == null:
			_helper_inst = HELPER_SCRIPT.new()
		return _helper_inst.calculate_tier(pos)
	return chain.execute_next([pos])

func generate_chunk(chain: ModLoaderHookChain, noise: Noise) -> void:
	chain.execute_next([noise])
	if Gvars and int(Gvars.level) == 101:
		var chunk = chain.reference_object
		if chunk:
			if _helper_inst == null:
				_helper_inst = HELPER_SCRIPT.new()
			_helper_inst.tag_uxo_tiles(chunk)

func destroy_tile(chain: ModLoaderHookChain, idx: int, tile_properties: Dictionary) -> void:
	if Gvars and int(Gvars.level) == 101:
		var chunk = chain.reference_object
		if chunk:
			if _helper_inst == null:
				_helper_inst = HELPER_SCRIPT.new()
			_helper_inst.handle_tile_destroyed(chunk, idx, tile_properties)
	chain.execute_next([idx, tile_properties])

func generate_chests(chain: ModLoaderHookChain, current_block_chest_locations: Array[Vector2i]) -> Array[Vector2i]:
	var locs: Array[Vector2i] = chain.execute_next([current_block_chest_locations])
	if Gvars and int(Gvars.level) == 101:
		var chunk = chain.reference_object
		if chunk:
			if _helper_inst == null:
				_helper_inst = HELPER_SCRIPT.new()
			locs = _helper_inst.spawn_cryo_pods(chunk, locs)
	return locs
