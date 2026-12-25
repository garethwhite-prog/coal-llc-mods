extends Object

func load_save(chain: ModLoaderHookChain, _save: Dictionary) -> void:
	chain.execute_next([_save])
	var inv = chain.reference_object as Inventory
	if not inv:
		return
	if inv.maxStack < -1.0 or is_nan(inv.maxStack):
		inv.maxStack = 1e+24
	var repaired_total: float = 0.0
	for slot in inv.items:
		if slot and slot.item and slot.item != Inventory.EMPTY:
			if slot.count < 0.0 or is_nan(slot.count):
				slot.count = abs(slot.count) if not is_nan(slot.count) else 0.0
			repaired_total += slot.count
	if inv.inventoryCount < 0.0 or is_nan(inv.inventoryCount):
		inv.inventoryCount = repaired_total
