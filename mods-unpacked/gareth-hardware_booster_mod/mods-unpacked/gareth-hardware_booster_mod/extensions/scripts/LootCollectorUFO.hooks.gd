extends Object

func check_inventory_count(chain: ModLoaderHookChain) -> void:
	var ufo = chain.reference_object
	if not is_instance_valid(ufo) or not ("inventory" in ufo) or not ("maxInventoryCount" in ufo):
		chain.execute_next([])
		return

	var cur_max: float = float(ufo.maxInventoryCount)
	if "StateLabel" in ufo and is_instance_valid(ufo.StateLabel):
		if float(ufo.get_meta("hb_last_max_cap", -1.0)) != cur_max:
			ufo.set_meta("hb_last_max_cap", cur_max)
			ufo.StateLabel.text = Gconsts.add_comma_to_float_no_dp(cur_max)

	var capacity_mult: float = 1.0
	if Gvars and ("passives" in Gvars) and Gvars.passives:
		capacity_mult += float(Gvars.passives.employee_collector_capacity)

	var max_cap: float = cur_max * capacity_mult
	if float(ufo.inventory.inventoryCount) >= max_cap:
		ufo.set_deferred("monitorable", false)
		if "States" in ufo and ("RETURNING_TO_BASE" in ufo.States):
			ufo.state = ufo.States.RETURNING_TO_BASE
		if "baseCoords" in ufo and "models" in ufo and is_instance_valid(ufo.models):
			if ufo.baseCoords.x < ufo.global_position.x:
				ufo.models.scale.x = -1
			else:
				ufo.models.scale.x = 1
