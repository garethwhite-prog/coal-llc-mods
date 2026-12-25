extends Object

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var pickup = chain.reference_object as ItemPickup
	if is_instance_valid(pickup):
		if pickup.is_in_group("chunkloaders"):
			pickup.remove_from_group("chunkloaders")
		pickup.can_sleep = true

func _process(chain: ModLoaderHookChain, _delta: float) -> void:
	var pickup = chain.reference_object as ItemPickup
	if not is_instance_valid(pickup):
		chain.execute_next([_delta])
		return
	if Gvars and Gvars.live_loot_count > 60:
		pickup.tick = (pickup.tick + 1) % 1000000
		if not pickup.being_merged:
			if pickup.linear_velocity.length_squared() > 1.0:
				if (pickup.tick % 20) == 0:
					pickup.mergeWithNeighbours()
			else:
				if (pickup.tick % 45) == 0:
					pickup.mergeWithNeighbours()
