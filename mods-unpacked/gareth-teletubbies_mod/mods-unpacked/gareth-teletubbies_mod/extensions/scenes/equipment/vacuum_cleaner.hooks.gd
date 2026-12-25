extends Object

const FACTORY := preload("res://mods-unpacked/gareth-teletubbies_mod/scripts/teletubbies_texture_factory.gd")

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	chain.execute_next([delta])
	var vac = chain.reference_object
	if not is_instance_valid(vac):
		return

	var lvl: int = 1
	if Gvars and ("bonus_equipment_manager" in Gvars) and Gvars.bonus_equipment_manager:
		if "vacuum_level" in Gvars.bonus_equipment_manager:
			lvl = int(Gvars.bonus_equipment_manager.vacuum_level)

	if int(vac.get_meta("noo_noo_applied_lvl", 0)) == lvl:
		return

	var vac_end = vac.find_child("VacuumEnd", true, false)
	if is_instance_valid(vac_end) and vac_end is Sprite2D:
		vac.set_meta("noo_noo_applied_lvl", lvl)
		vac_end.texture = FACTORY.create_noo_noo_texture(lvl)
		vac_end.scale = Vector2(1.5, 1.5)
