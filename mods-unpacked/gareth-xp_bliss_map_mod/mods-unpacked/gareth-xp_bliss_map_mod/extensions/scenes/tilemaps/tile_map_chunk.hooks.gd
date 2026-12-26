extends Object

func lvl_from_global_pos(chain: ModLoaderHookChain, pos: Vector2i) -> int:
	if Gvars and ("level" in Gvars) and Gvars.level == 107:
		var helper_script = load("res://mods-unpacked/gareth-xp_bliss_map_mod/helpers/XpBlissMapHelper.gd")
		if helper_script:
			return helper_script.compute_stratum(pos)
	return chain.execute_next([pos])

func damage_tile_idx(chain: ModLoaderHookChain, idx: int, damage: float) -> void:
	if Gvars and ("level" in Gvars) and Gvars.level == 107:
		var chunk = chain.reference_object
		if chunk and chunk.has_method("array_to_global_pos"):
			var gpos: Vector2i = Vector2i(chunk.array_to_global_pos(idx))
			var helper_script = load("res://mods-unpacked/gareth-xp_bliss_map_mod/helpers/XpBlissMapHelper.gd")
			if helper_script:
				damage = helper_script.scale_damage_for_pos(gpos, damage)
	chain.execute_next([idx, damage])
