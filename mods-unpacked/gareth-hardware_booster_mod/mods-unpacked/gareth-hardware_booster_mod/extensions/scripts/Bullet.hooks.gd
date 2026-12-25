extends Object

func fired(chain: ModLoaderHookChain, p_global_position, p_direction, p_speed, p_damage, p_distance) -> void:
	var b = chain.reference_object as Bullet
	if not is_instance_valid(b):
		chain.execute_next([p_global_position, p_direction, p_speed, p_damage, p_distance])
		return
	var dir: Vector2 = p_direction
	if dir.length_squared() < 0.0001:
		dir = Vector2(1.0, 0.0)
	else:
		dir = dir.normalized() * 64.0
	var safe_speed: float = clampf(float(p_speed), 140.0, 900.0)
	var safe_dist: float = clampf(float(p_distance), 48.0, 640.0)
	var safe_dmg: float = float(p_damage)
	if is_nan(safe_dmg) or is_inf(safe_dmg):
		safe_dmg = 1.0e+24
	b.set_physics_process(true)
	chain.execute_next([p_global_position, dir, safe_speed, safe_dmg, safe_dist])

func turn_off(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var b = chain.reference_object as Bullet
	if is_instance_valid(b):
		b.set_physics_process(false)

func _physics_process(chain: ModLoaderHookChain, delta: float) -> void:
	var b = chain.reference_object as Bullet
	if not is_instance_valid(b) or not b.is_live or not is_instance_valid(b.tilemap):
		if is_instance_valid(b):
			b.set_physics_process(false)
		return
	var gp: Vector2 = b.global_position
	if b.tilemap.is_tile_breakable_pos(gp):
		if b.tilemap.isTileAlive(gp):
			b.tilemap.damageTile(gp, b.damage)
			b.turn_off()
			return
	elif b.tilemap.is_tile_collision_pos(gp):
		b.turn_off()
		return
	b.position = b.position.move_toward(b.position + b.direction, b.speed * delta)
	if b._initial_pos.distance_squared_to(b.position) > b._distanceSquared:
		b.turn_off()
