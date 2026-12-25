extends Object

static var combo_count: int = 0
static var last_mine_time: float = 0.0


func mine_action(chain: ModLoaderHookChain) -> void:
	var player := chain.reference_object as Player
	var now: float = Time.get_ticks_msec() / 1000.0
	if (now - last_mine_time) > 2.2:
		combo_count = 0
	last_mine_time = now
	combo_count = mini(combo_count + 1, 5)

	if player and player.animation_tool:
		player.animation_tool.speed_scale = 1.0 + (combo_count * 0.4)

	if combo_count >= 5 and player:
		var strike_pos: Vector2 = player.pointer_global_pos if player.mine_where_mouse_is else player.global_position
		var p_str: float = float(player.pickaxe_strength) if ("pickaxe_strength" in player) else 30.0
		var s_buff: float = float(player.strength_buff) if ("strength_buff" in player) else 1.0
		var dmg_passive: float = 1.0
		if Gvars and ("passives" in Gvars) and Gvars.passives:
			dmg_passive += float(Gvars.passives.player_pickaxe_mining_damage)
		var shock_dmg: float = maxf(60.0, p_str * s_buff * dmg_passive * 2.5)
		Bus.BombExplode.emit(strike_pos, 3.5, shock_dmg)
		combo_count = 0

	chain.execute_next()
