class_name IncreaseStackSizeFloat
extends BuyEffect

@export var max_stack_to_add: float = 0.0

func buy_effect(shop_item: Item, _count: int) -> void:
	if (Gvars.CashCount - shop_item.itemBuyPrice) >= 0.0:
		Gvars.CashCount -= shop_item.itemBuyPrice
		var player_inv: Inventory = load("res://resources/Inventories/PlayerInventory.tres")
		if player_inv:
			if player_inv.maxStack < -1.0 or is_nan(player_inv.maxStack):
				player_inv.maxStack = abs(player_inv.maxStack) if not is_nan(player_inv.maxStack) else 1000.0
			player_inv.maxStack += max_stack_to_add
			player_inv.initialise_slots()
		shop_item.itemUnlocked = false
