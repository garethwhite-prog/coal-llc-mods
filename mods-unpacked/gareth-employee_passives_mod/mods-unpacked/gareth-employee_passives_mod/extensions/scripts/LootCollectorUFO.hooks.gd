extends Object

const HELPER := preload("res://mods-unpacked/gareth-employee_passives_mod/helpers/EmployeePassivesHelper.gd")

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	chain.execute_next([delta])
	var ufo = chain.reference_object
	if is_instance_valid(ufo):
		HELPER.process_collector(ufo, delta)
