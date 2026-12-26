extends Object

func lvl_from_global_pos(chain: ModLoaderHookChain, pos: Vector2i) -> int:
	if Gvars and ("level" in Gvars) and Gvars.level == 106:
		var helper_script = load("res://mods-unpacked/gareth-minecraft_map_mod/helpers/MinecraftMapHelper.gd")
		if helper_script:
			return helper_script.compute_stratum(pos)
	return chain.execute_next([pos])

func generate_chunk(chain: ModLoaderHookChain, noise: Noise) -> void:
	chain.execute_next([noise])
	if Gvars and ("level" in Gvars) and Gvars.level == 106:
		var helper_script = load("res://mods-unpacked/gareth-minecraft_map_mod/helpers/MinecraftMapHelper.gd")
		if helper_script:
			helper_script.carve_voxel_caves(chain.reference_object)
