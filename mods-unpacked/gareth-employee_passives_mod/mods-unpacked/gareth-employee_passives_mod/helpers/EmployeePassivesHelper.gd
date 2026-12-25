class_name EmployeePassivesHelper
extends RefCounted

const PULL_INTERVAL: int = 4

static var _cached_loot_drops: Node = null
static var _lookup_cooldown: int = 0

static func get_passive_stat(stat_name: String) -> float:
	if not Gvars:
		return 0.0
	if ("custom_passives" in Gvars) and (Gvars.custom_passives is Dictionary) and Gvars.custom_passives.has(stat_name):
		return float(Gvars.custom_passives[stat_name])
	if ("passives" in Gvars) and Gvars.passives:
		if Gvars.passives.has_meta(stat_name):
			return float(Gvars.passives.get_meta(stat_name))
		if stat_name in Gvars.passives:
			return float(Gvars.passives.get(stat_name))
	return 0.0

static func get_loot_drops_node(node: Node) -> Node:
	if is_instance_valid(_cached_loot_drops) and _cached_loot_drops.is_inside_tree():
		return _cached_loot_drops
	if _lookup_cooldown > 0:
		_lookup_cooldown -= 1
		return null
	_lookup_cooldown = 30
	var tree: SceneTree = node.get_tree()
	if not tree or not tree.current_scene:
		return null
	_cached_loot_drops = tree.current_scene.find_child("LootDrops", true, false)
	return _cached_loot_drops

static func process_miner(miner: Node2D, delta: float) -> void:
	var range_stat: float = get_passive_stat("employee_miner_range")
	var speed_stat: float = get_passive_stat("employee_miner_pickup_speed")
	if range_stat <= 0.0 and speed_stat <= 0.0:
		return

	if range_stat > 0.0 and ("pickaxe_range" in miner):
		var target_range: int = int(round(3.0 * (1.0 + range_stat)))
		if int(miner.pickaxe_range) != target_range:
			miner.pickaxe_range = target_range
			miner.search_range = mini(64, int(round(10.0 * (1.0 + range_stat))))

	var is_moving: bool = false
	if ("state" in miner) and ("States" in miner):
		is_moving = (miner.state == miner.States.MOVING_TO_TARGET)

	if speed_stat > 0.0 and is_moving and ("velocity" in miner):
		miner.velocity.x *= (1.0 + speed_stat)

	if range_stat > 0.0 and is_moving and ("target_pos" in miner):
		var reach: float = 16.0 * (1.0 + range_stat)
		if abs(miner.global_position.x - miner.target_pos.x) < reach:
			if "mining_animation_player" in miner:
				miner.mining_animation_player.play("mining")
			miner.state = miner.States.MINING

	if speed_stat > 0.0:
		var tick: int = int(miner.get_meta("ep_pull_tick", 0)) + 1
		miner.set_meta("ep_pull_tick", tick)
		if (tick % PULL_INTERVAL) != 0:
			return
		var loot_mgr: Node = get_loot_drops_node(miner)
		if not is_instance_valid(loot_mgr) or loot_mgr.get_child_count() == 0:
			return
		var radius: float = 52.0 * (1.0 + range_stat)
		var pull_step: float = 260.0 * (1.0 + speed_stat) * delta * float(PULL_INTERVAL)
		var m_pos: Vector2 = miner.global_position
		var r_sq: float = radius * radius
		for child in loot_mgr.get_children():
			if is_instance_valid(child) and ("global_position" in child):
				var d_sq: float = m_pos.distance_squared_to(child.global_position)
				if d_sq <= r_sq and d_sq > 1.0:
					var dir: Vector2 = (m_pos - child.global_position).normalized()
					child.global_position += dir * pull_step

static func process_collector(ufo: Node2D, delta: float) -> void:
	var range_stat: float = get_passive_stat("collector_range")
	if range_stat <= 0.0:
		return

	var tick: int = int(ufo.get_meta("ep_pull_tick", 0)) + 1
	ufo.set_meta("ep_pull_tick", tick)
	if (tick % PULL_INTERVAL) != 0:
		return

	var loot_mgr: Node = get_loot_drops_node(ufo)
	if not is_instance_valid(loot_mgr) or loot_mgr.get_child_count() == 0:
		return

	var magnet_radius: float = 64.0 * (1.0 + range_stat)
	var pull_step: float = 350.0 * (1.0 + range_stat * 0.5) * delta * float(PULL_INTERVAL)
	var u_pos: Vector2 = ufo.global_position
	var r_sq: float = magnet_radius * magnet_radius
	for child in loot_mgr.get_children():
		if is_instance_valid(child) and ("global_position" in child):
			var d_sq: float = u_pos.distance_squared_to(child.global_position)
			if d_sq <= r_sq:
				if d_sq < 324.0:
					if child.has_method("pickup"):
						child.pickup(ufo)
					elif ufo.has_method("on_ItemPickup") and ("pickupItem" in child):
						ufo.on_ItemPickup(child.pickupItem, ufo)
						child.queue_free()
				elif d_sq > 1.0:
					var dir: Vector2 = (u_pos - child.global_position).normalized()
					child.global_position += dir * pull_step
