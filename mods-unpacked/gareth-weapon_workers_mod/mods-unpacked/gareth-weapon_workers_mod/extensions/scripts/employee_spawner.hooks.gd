extends Object

const UNIT_SCRIPT_PATH := "res://mods-unpacked/gareth-weapon_workers_mod/scripts/weapon_worker_unit.gd"
const MAX_VISUAL_PER_TYPE: int = 10
const MAX_TOTAL_WEAPON_ENTITIES: int = 24

func load_employees(chain: ModLoaderHookChain) -> void:
	var _sp = chain.reference_object
	if is_instance_valid(_sp) and ("employee_manager" in _sp) and _sp.employee_manager:
		_sp.employee_manager.employees.erase(EmployeeLevel.EmployeeLevelNames.NOTHING)
	chain.execute_next([])
	var spawner = chain.reference_object
	if not is_instance_valid(spawner):
		return

	var tree: SceneTree = spawner.get_tree()
	if not tree or not tree.root:
		return
	var reg: Node = tree.root.get_node_or_null("WeaponWorkerRegistry")
	if not reg or not reg.has_method("get_all_defs"):
		return

	var unit_script: GDScript = load(UNIT_SCRIPT_PATH)
	if not unit_script:
		return

	var defs: Dictionary = reg.call("get_all_defs")
	var hired_types: Array = []
	var total_hired_all: int = 0
	for worker_id in defs.keys():
		var cnt: int = int(reg.call("get_count", worker_id))
		if cnt > 0:
			hired_types.append({"def": defs[worker_id], "count": cnt})
			total_hired_all += cnt

	if hired_types.is_empty():
		return

	var parent_mine: Node = spawner.get_parent()
	if not is_instance_valid(parent_mine):
		return

	# Spawn right near the Player so Weapon Workers are immediately visible & active!
	var spawn_origin: Vector2 = spawner.global_position
	var p_node: Node = parent_mine.get_node_or_null("Player")
	if p_node is Node2D:
		spawn_origin = (p_node as Node2D).global_position

	# Never spawn more than 10 entities per type (and <= 24 total); extra workers power up damage/overcharge!
	var fair_cap: int = mini(MAX_VISUAL_PER_TYPE, maxi(1, int(floor(float(MAX_TOTAL_WEAPON_ENTITIES) / float(hired_types.size())))))
	var spawned_total: int = 0

	for entry in hired_types:
		var def: Dictionary = entry["def"]
		var total_cnt: int = int(entry["count"])
		var visual_entities: int = mini(total_cnt, fair_cap)
		var power_stack: float = float(total_cnt) / float(visual_entities)

		for _i in range(visual_entities):
			var unit := Node2D.new()
			unit.set_script(unit_script)
			unit.worker_def = def
			unit.stacked_count = power_stack
			unit.total_type_count = total_cnt
			if "tile_map_manager" in spawner:
				unit.tilemap = spawner.tile_map_manager
			unit.global_position = spawn_origin + Vector2(randf_range(-56.0, 56.0), randf_range(-34.0, -10.0))
			parent_mine.call_deferred("add_child", unit)
			spawned_total += 1

	ModLoaderLog.info(
		"Deployed %d Weapon Worker entities (max %d/type) representing %d total hired workers." % [spawned_total, MAX_VISUAL_PER_TYPE, total_hired_all],
		"gareth-weapon_workers_mod"
	)
