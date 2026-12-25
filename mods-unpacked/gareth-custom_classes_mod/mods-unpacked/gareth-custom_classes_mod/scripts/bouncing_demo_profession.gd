class_name BouncingDemoProfession
extends Profession

func _profession_effect(data: Dictionary) -> Dictionary:
	if data.has("inventory_starters"):
		var starter: Item = null
		if ResourceLoader.exists("res://resources/Items/Equipment/Bombs/weak_bomb.tres"):
			starter = load("res://resources/Items/Equipment/Bombs/weak_bomb.tres")
		elif ResourceLoader.exists("res://resources/Items/Equipment/Pickaxes/Pickaxe-Shoddy.tres"):
			starter = load("res://resources/Items/Equipment/Pickaxes/Pickaxe-Shoddy.tres")
		if starter:
			data["inventory_starters"] = [{
				"item": starter,
				"count": 8
			}]

	if data.has("unlocked_passives"):
		data["unlocked_passives"] = [
			"bomb_damage",
			"mortar_gun_damage",
			"mortar_gun_rate",
			"player_sprint_speed",
			"player_jump_velocity",
			"player_climb_speed"
		]

	return data
