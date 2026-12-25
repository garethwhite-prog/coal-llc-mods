extends Object

const HELPER := preload("res://mods-unpacked/gareth-custom_classes_mod/scripts/custom_classes_helper.gd")

func reset_resources(chain: ModLoaderHookChain) -> void:
	HELPER.sanitize_resources_to_save(chain.reference_object)
	chain.execute_next([])

func save_Gvars(chain: ModLoaderHookChain) -> Dictionary:
	var result: Dictionary = chain.execute_next([])
	return HELPER.save_custom_profession(result, chain.reference_object)

func load_Gvars(chain: ModLoaderHookChain, save: Dictionary) -> void:
	var g = chain.reference_object
	if is_instance_valid(g) and save.has("Gvars") and save["Gvars"].has("profession") and ("profession_manager" in g) and g.profession_manager:
		var saved_id: int = int(save["Gvars"]["profession"])
		if not g.profession_manager.all_professions.has(saved_id):
			save = save.duplicate(true)
			save["Gvars"]["profession"] = 0
	chain.execute_next([save])
	HELPER.load_custom_profession(g, save)
