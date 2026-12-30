extends Object

func roll_loot(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var chest = chain.reference_object
	if not is_instance_valid(chest) or not Gvars:
		return
	# Only grant bonus endgame weapons in deep mine chests (y > 1600px)
	if not ("global_position" in chest) or float(chest.global_position.y) < 1600.0:
		return
	if randf() < 0.15 and ("item_unlocks" in Gvars) and Gvars.item_unlocks:
		var iu = Gvars.item_unlocks
		if ("all_equipment_items" in iu) and iu.all_equipment_items is Array and iu.all_equipment_items.size() > 0:
			var candidates: Array = []
			for it in iu.all_equipment_items:
				if is_instance_valid(it) and ("itemBuyPrice" in it) and float(it.itemBuyPrice) >= 10000000.0:
					candidates.append(it)
			if candidates.size() > 0:
				chest.item_contents = candidates[randi() % candidates.size()]
