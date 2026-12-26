extends Object

const HELPER := preload("res://mods-unpacked/gareth-scrap_and_delivery_mod/helpers/ScrapBarHelper.gd")

func load_inventory(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var grid = chain.reference_object
	if is_instance_valid(grid) and grid is GridContainer:
		HELPER.inject_scrap_bar.call_deferred(grid)
