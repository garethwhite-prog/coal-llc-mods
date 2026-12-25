class_name FallbackCustomProfession
extends Profession

var fallback_starter_path: String = ""

func _profession_effect(data: Dictionary) -> Dictionary:
	if data.has("inventory_starters") and fallback_starter_path != "" and ResourceLoader.exists(fallback_starter_path):
		var item_res = load(fallback_starter_path)
		if item_res and ("itemEquipEffect" in item_res) and item_res.itemEquipEffect != null:
			data["inventory_starters"] = [{
				"item": item_res,
				"count": 1
			}]

	if data.has("unlocked_passives") and (data["unlocked_passives"] is Array) and data["unlocked_passives"].is_empty():
		data["unlocked_passives"] = [
			"player_pickaxe_mining_speed",
			"player_pickaxe_mining_damage",
			"employee_miner_speed",
			"employee_miner_damage",
			"player_sprint_speed",
			"player_jump_velocity",
			"player_climb_speed"
		]

	return data
