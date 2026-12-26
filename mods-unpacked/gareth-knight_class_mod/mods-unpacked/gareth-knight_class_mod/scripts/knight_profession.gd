class_name KnightProfession
extends Profession

func _profession_effect(data: Dictionary) -> Dictionary:
	if Gvars and ("passives" in Gvars) and Gvars.passives:
		for stat in ["sword_damage", "sword_speed", "sword_range"]:
			if not Gvars.passives.has_meta(stat):
				Gvars.passives.set_meta(stat, 0.0)

	if data.has("inventory_starters"):
		var sword_res = null
		var root = Engine.get_main_loop().root
		var mod_node = root.get_node_or_null("ModLoader/gareth-knight_class_mod")
		if mod_node == null:
			var ml = root.get_node_or_null("ModLoader")
			if ml:
				mod_node = ml.find_child("gareth-knight_class_mod", true, false)
		if mod_node and ("starter_weapon" in mod_node) and mod_node.starter_weapon:
			sword_res = mod_node.starter_weapon
		elif ResourceLoader.exists("res://mods-unpacked/gareth-knight_class_mod/items/KnightSword_01_shoddy.tres"):
			sword_res = load("res://mods-unpacked/gareth-knight_class_mod/items/KnightSword_01_shoddy.tres")
		if sword_res:
			data["inventory_starters"] = [{
				"item": sword_res,
				"count": 1
			}]

	if data.has("unlocked_passives"):
		data["unlocked_passives"] = [
			"sword_damage",
			"sword_speed",
			"sword_range",
			"employee_miner_speed",
			"employee_miner_damage",
			"employee_miner_range",
			"employee_miner_pickup_speed",
			"employee_collector_speed",
			"employee_collector_capacity",
			"collector_range",
			"player_sprint_speed",
			"player_jump_velocity",
			"player_climb_speed"
		]

	return data
