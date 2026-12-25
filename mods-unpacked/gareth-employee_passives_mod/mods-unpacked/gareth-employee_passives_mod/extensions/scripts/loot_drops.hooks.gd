extends Object

func find_loot(chain: ModLoaderHookChain, collector) -> void:
	var ld = chain.reference_object
	if is_instance_valid(ld) and Gvars:
		var range_stat: float = 0.0
		if ("custom_passives" in Gvars) and (Gvars.custom_passives is Dictionary) and Gvars.custom_passives.has("collector_range"):
			range_stat = float(Gvars.custom_passives["collector_range"])
		elif ("passives" in Gvars) and Gvars.passives:
			if Gvars.passives.has_meta("collector_range"):
				range_stat = float(Gvars.passives.get_meta("collector_range"))
			elif "collector_range" in Gvars.passives:
				range_stat = float(Gvars.passives.get("collector_range"))
		if range_stat > 0.0 and ("collector_sample_live_limit" in ld):
			ld.collector_sample_live_limit = int(round(25.0 * (1.0 + range_stat)))
	chain.execute_next([collector])
