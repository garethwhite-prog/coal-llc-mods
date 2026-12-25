class_name SinclairityProfession
extends Profession

func _profession_effect(data: Dictionary) -> Dictionary:
	var root = Engine.get_main_loop().root
	var mod_node = root.get_node_or_null("ModLoader/gareth-sinclairity_class_mod")
	if mod_node == null:
		var ml = root.get_node_or_null("ModLoader")
		if ml:
			mod_node = ml.find_child("gareth-sinclairity_class_mod", true, false)
	if mod_node and "starter_weapon" in mod_node and mod_node.starter_weapon:
		if data.has("inventory_starters"):
			data["inventory_starters"] = [{
				"item": mod_node.starter_weapon,
				"count": 1
			}]

	if not data.has("items_locked"):
		data["items_locked"] = []
	data["items_locked"].append_array([
		"pickaxe", "axe", "battleaxe", "drill", "pistol", "shotgun", "rifle",
		"minigun", "staff", "water_staff", "poison_staff", "bomb", "mortar_gun",
		"tank", "jet", "orb", "laser", "flamethrower", "water_gun", "poison_gun",
		"boxing_glove", "roundhouse_kick", "turret", "sword", "bouncing_ball", "fracker"
	])

	if data.has("unlocked_passives"):
		data["unlocked_passives"] = [
			"sinclair_melt_damage",
			"sinclair_beam_width",
			"sinclair_spectrum_ticks",
			"player_sprint_speed",
			"player_jump_velocity",
			"player_climb_speed"
		]

	return data