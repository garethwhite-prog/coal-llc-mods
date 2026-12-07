extends Object

const STOCKPILABLE_TYPES := ["coal", "gem", "mineral"]

func drop_off_coal(chain: ModLoaderHookChain) -> void:
	var sp = chain.reference_object
	if not is_instance_valid(sp) or not ("player" in sp) or not is_instance_valid(sp.player) or not ("inventory" in sp.player) or not sp.player.inventory:
		return

	# Prevent vanilla Stockpile.drop_off_coal() from calling create_tween() with zero Tweeners
	# when the player has no stockpilable ores/gems/minerals in their inventory.
	var has_depositable := false
	for inv_item in sp.player.inventory.items:
		if inv_item and inv_item.item and inv_item.count > 0 and (inv_item.item.itemType in STOCKPILABLE_TYPES):
			has_depositable = true
			break
	if not has_depositable:
		return

	chain.execute_next([])
