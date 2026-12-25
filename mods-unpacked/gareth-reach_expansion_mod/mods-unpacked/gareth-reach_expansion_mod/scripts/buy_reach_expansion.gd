extends BuyEffect

func buy_effect(shop_item: Item, count: int) -> void:
	if count <= 0:
		return
	if Gvars.CashCount < shop_item.itemBuyPrice:
		return
	if Gvars and ("passives" in Gvars) and Gvars.passives:
		Gvars.CashCount -= shop_item.itemBuyPrice
		var cur: float = float(Gvars.passives.get_meta("player_reach_bonus", 0.0))
		Gvars.passives.set_meta("player_reach_bonus", cur + 1.0)
		shop_item.itemUnlocked = false
		Bus.UpdateUI.emit()
