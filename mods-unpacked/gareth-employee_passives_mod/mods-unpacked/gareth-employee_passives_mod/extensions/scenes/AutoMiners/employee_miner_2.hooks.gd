extends Object

const HELPER := preload("res://mods-unpacked/gareth-employee_passives_mod/helpers/EmployeePassivesHelper.gd")

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	var miner = chain.reference_object
	if is_instance_valid(miner):
		HELPER.process_miner(miner, delta)
	chain.execute_next([delta])
