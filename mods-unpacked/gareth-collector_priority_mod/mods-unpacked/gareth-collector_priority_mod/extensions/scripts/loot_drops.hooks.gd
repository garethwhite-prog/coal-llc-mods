extends Object

const HELPER := preload("res://mods-unpacked/gareth-collector_priority_mod/helpers/CollectorPriorityHelper.gd")

func find_loot(chain: ModLoaderHookChain, collector) -> void:
	var ld = chain.reference_object as LootDropsManager
	if not is_instance_valid(ld) or not is_instance_valid(collector):
		chain.execute_next([collector])
		return

	if HELPER.find_loot_with_priority(ld, collector):
		return

	chain.execute_next([collector])
