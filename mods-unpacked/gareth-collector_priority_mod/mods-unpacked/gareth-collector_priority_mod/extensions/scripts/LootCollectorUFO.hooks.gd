extends Object

const HELPER := preload("res://mods-unpacked/gareth-collector_priority_mod/helpers/CollectorPriorityHelper.gd")

func drop_off_in_stockpile(chain: ModLoaderHookChain) -> void:
	var ufo = chain.reference_object as LootCollector
	if is_instance_valid(ufo):
		HELPER.deliver_to_tabatha_if_needed(ufo)
	chain.execute_next([])
