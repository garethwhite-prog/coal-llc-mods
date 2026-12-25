extends Object

func _process(chain: ModLoaderHookChain, delta: float) -> void:
	var sp = chain.reference_object
	if is_instance_valid(sp):
		var extra_reach: float = 0.0
		if Gvars and ("passives" in Gvars) and Gvars.passives and Gvars.passives.has_meta("player_reach_bonus"):
			extra_reach = float(Gvars.passives.get_meta("player_reach_bonus")) * 24.0
		if extra_reach > 0.0:
			var player: Node2D = null
			if sp.has_meta("reach_cached_player"):
				var cached = sp.get_meta("reach_cached_player")
				if is_instance_valid(cached):
					player = cached
			if player == null and Game and ("current_node" in Game) and is_instance_valid(Game.current_node):
				var p = Game.current_node.get_node_or_null("Player")
				if p is Node2D:
					player = p as Node2D
					sp.set_meta("reach_cached_player", player)
			if is_instance_valid(player) and ("global_position" in sp):
				var dist_sq: float = player.global_position.distance_squared_to(sp.global_position)
				var reach_px: float = 64.0 + extra_reach
				if dist_sq <= reach_px * reach_px and ("interactable" in sp):
					sp.interactable = true
	chain.execute_next([delta])
