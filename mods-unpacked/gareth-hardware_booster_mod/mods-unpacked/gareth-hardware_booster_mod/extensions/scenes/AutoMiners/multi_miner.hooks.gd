extends Object

func set_range(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var miner = chain.reference_object
	if is_instance_valid(miner) and ("search_range" in miner):
		if int(miner.search_range) > 64:
			miner.search_range = 64
