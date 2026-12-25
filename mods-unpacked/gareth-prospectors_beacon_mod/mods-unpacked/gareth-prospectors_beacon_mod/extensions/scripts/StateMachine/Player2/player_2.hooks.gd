extends Object

static var last_pulse: float = 0.0


func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	chain.execute_next([delta])

	var player := chain.reference_object as Player
	if not player or not player.is_inside_tree():
		return

	var now: float = Time.get_ticks_msec() / 1000.0
	if (now - last_pulse) > 4.5:
		last_pulse = now
		var player_pos: Vector2 = player.global_position
		var ping_offset := Vector2(randf_range(-64.0, 64.0), randf_range(16.0, 80.0))
		var p_str: float = float(player.pickaxe_strength) if ("pickaxe_strength" in player) else 30.0
		var dmg_passive: float = 1.0
		if Gvars and ("passives" in Gvars) and Gvars.passives:
			dmg_passive += float(Gvars.passives.player_pickaxe_mining_damage)
		var pulse_dmg: float = maxf(25.0, p_str * dmg_passive * 0.5)
		Bus.DamageTile.emit(player_pos + ping_offset, pulse_dmg)
