class_name ChronoIndustrialistEquipEffect
extends EquipEffect

@export var damage: float = 24.0
@export var strike_rate: float = 0.18

var weapon_visual: Sprite2D = null
var clock_halo: Line2D = null
var fire_cooldown: float = 0.0
var _is_using: bool = false
var _auto_fire_toggle: bool = false
var audio_player: AudioStreamPlayer2D = null
var _strike_count: int = 0
var _rewind_accum: float = 0.0
var _halo_angle: float = 0.0
var _echo_fields: Array = []

func start(player, item) -> void:
	if "tool" in player and player.tool:
		player.tool.visible = false
	if "equipped_item_sprite" in player and player.equipped_item_sprite:
		player.equipped_item_sprite.visible = false

	if ResourceLoader.exists("res://assets/sound/sound effects/laser.wav"):
		audio_player = AudioStreamPlayer2D.new()
		audio_player.stream = load("res://assets/sound/sound effects/laser.wav")
		audio_player.volume_db = -6.0
		player.add_child(audio_player)
	elif ResourceLoader.exists("res://assets/sound/sound effects/SwordHit.wav"):
		audio_player = AudioStreamPlayer2D.new()
		audio_player.stream = load("res://assets/sound/sound effects/SwordHit.wav")
		player.add_child(audio_player)

	weapon_visual = Sprite2D.new()
	weapon_visual.texture = item.itemTexture
	if item.itemTexture:
		var max_dim: int = maxi(item.itemTexture.get_width(), item.itemTexture.get_height())
		if max_dim > 24:
			var sc: float = 20.0 / float(max_dim)
			weapon_visual.scale = Vector2(sc, sc)
			weapon_visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	weapon_visual.offset = Vector2(8.0, 0.0)
	weapon_visual.position = Vector2(4.0, -5.0)
	weapon_visual.z_index = 6
	weapon_visual.visible = true
	player.add_child(weapon_visual)

	# Subtle golden chronometric emitter ring around the muzzle
	clock_halo = Line2D.new()
	clock_halo.width = 1.4
	clock_halo.default_color = Color(1.0, 0.86, 0.32, 0.72)
	for i in range(13):
		var a: float = float(i) * TAU / 12.0
		clock_halo.add_point(Vector2(cos(a), sin(a)) * 6.5)
	clock_halo.position = Vector2(12.0, 0.0)
	clock_halo.visible = false
	weapon_visual.add_child(clock_halo)

	_is_using = false
	_auto_fire_toggle = false
	_echo_fields.clear()

func end(player) -> void:
	if "tool" in player and player.tool:
		player.tool.visible = true
	if audio_player and is_instance_valid(audio_player):
		audio_player.queue_free()
	if weapon_visual and is_instance_valid(weapon_visual):
		weapon_visual.queue_free()
	_echo_fields.clear()
	_is_using = false
	_auto_fire_toggle = false

func physics_process(player, delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta

	var hand_origin: Vector2 = player.global_position + Vector2(0.0, -5.0)
	var pointer_pos: Vector2 = player.pointer_global_pos

	if weapon_visual and is_instance_valid(weapon_visual):
		var angle: float = (pointer_pos - hand_origin).angle()
		weapon_visual.rotation = angle
		weapon_visual.flip_v = (pointer_pos.x < hand_origin.x)
		if is_instance_valid(clock_halo):
			clock_halo.visible = _is_using
			if _is_using:
				_halo_angle += delta * 9.0
				clock_halo.rotation = _halo_angle

	if Input.is_action_pressed("useItem") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_is_using = true
	elif Input.is_action_just_released("useItem") or (not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not _auto_fire_toggle):
		_is_using = false

	if Input.is_action_just_pressed("toggle_use_item") or Input.is_action_just_pressed("rightMouseClick"):
		_auto_fire_toggle = not _auto_fire_toggle
		_is_using = _auto_fire_toggle

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_is_using = true

	if _is_using and fire_cooldown <= 0.0:
		_execute_chrono_strike(player)

	if not _echo_fields.is_empty():
		_tick_echo_fields(player, delta)

func _get_passive_stat(stat_name: String) -> float:
	if not Gvars or not ("passives" in Gvars) or not Gvars.passives:
		return 0.0
	var p = Gvars.passives
	if p.has_meta(stat_name):
		return float(p.get_meta(stat_name))
	if stat_name in p:
		return float(p.get(stat_name))
	return 0.0

func _execute_chrono_strike(player) -> void:
	var rate_mult: float = 1.0 + _get_passive_stat("chrono_tick_rate")
	fire_cooldown = maxf(0.04, strike_rate / rate_mult)
	_strike_count += 1

	var is_stasis_burst: bool = (_strike_count % 6 == 0)

	if audio_player and is_instance_valid(audio_player):
		audio_player.pitch_scale = randf_range(0.82, 0.95) if is_stasis_burst else randf_range(1.30, 1.58)
		audio_player.play()

	var hand_origin: Vector2 = player.global_position + Vector2(0.0, -5.0)
	var pointer_pos: Vector2 = player.pointer_global_pos
	var raw_vec: Vector2 = pointer_pos - hand_origin
	var dir: Vector2 = raw_vec.normalized() if raw_vec.length_squared() > 0.01 else Vector2.RIGHT
	var muzzle_pos: Vector2 = hand_origin + dir * 16.0

	if weapon_visual and is_instance_valid(weapon_visual):
		weapon_visual.position = Vector2(4.0, -5.0) - dir * 2.5
		var tween = player.create_tween()
		tween.tween_property(weapon_visual, "position", Vector2(4.0, -5.0), 0.05)

	var tilemap = player.tilemap
	if not tilemap:
		return

	var stasis_bonus: float = _get_passive_stat("chrono_stasis_duration")
	var dmg_mult: float = 1.0 + _get_passive_stat("chrono_shockwave_damage")
	var eff_dmg: float = damage * dmg_mult * (2.25 if is_stasis_burst else 1.0)

	var max_reach: float = 136.0
	var hit_cell = null
	var hit_pos: Vector2 = hand_origin + (dir * max_reach)

	for dist in range(10, int(max_reach) + 1, 5):
		var test_pos: Vector2 = hand_origin + (dir * float(dist))
		var cell: Vector2i = tilemap.local_to_map(test_pos)
		if tilemap.is_tile_breakable(cell):
			hit_cell = cell
			hit_pos = tilemap.map_to_local(cell)
			break

	# Always render crisp dual-layer Golden-Cyan Chronometric Pulse Beam so every shot feels alive!
	_spawn_chrono_beam(player, muzzle_pos, hit_pos, is_stasis_burst)

	if hit_cell != null:
		if tilemap.has_method("damageTileCoords"):
			tilemap.damageTileCoords(hit_cell, eff_dmg)
		if "sparks_manager" in tilemap and tilemap.sparks_manager and tilemap.sparks_manager.has_method("add_spark"):
			tilemap.sparks_manager.add_spark(hit_pos)

		if is_stasis_burst:
			var burst_rad: float = 2.5 + minf(1.5, stasis_bonus * 0.6)
			_apply_stasis_aoe(tilemap, hit_cell, burst_rad, eff_dmg * 0.80)
			_spawn_clockwork_stasis_ring(player, hit_pos, burst_rad * 16.0)
			_pull_nearby_ores(player, hit_pos, burst_rad * 22.0)

			# Queue Temporal Echo Aftershocks (powered by chrono_stasis_duration!)
			var extra_echoes: int = 2 + mini(4, int(floor(stasis_bonus * 2.0)))
			if _echo_fields.size() < 8:
				_echo_fields.append({
					"cell": hit_cell,
					"pos": hit_pos,
					"rad": burst_rad * 0.85,
					"dmg": damage * dmg_mult * 0.70,
					"left": extra_echoes,
					"timer": 0.20
				})

			# Time-Dilation Rewind: actively mining rewinds bonus seconds onto the shift clock!
			_rewind_accum += 0.35 * (1.0 + stasis_bonus)
			if _rewind_accum >= 1.0 and Gvars and ("secondsLeft" in Gvars) and ("secondsPerRound" in Gvars):
				var gain_sec: int = int(floor(_rewind_accum))
				_rewind_accum -= float(gain_sec)
				var cap_sec: int = int(Gvars.secondsPerRound) + 30
				if int(Gvars.secondsLeft) < cap_sec:
					Gvars.secondsLeft = mini(cap_sec, int(Gvars.secondsLeft) + gain_sec)
					_spawn_rewind_toast(player, hand_origin + Vector2(0.0, -18.0), gain_sec)

func _apply_stasis_aoe(tilemap, center_cell: Vector2i, rad_tiles: float, aoe_dmg: float) -> void:
	var r_int: int = int(ceil(rad_tiles))
	var r_sq: float = rad_tiles * rad_tiles
	for dy in range(-r_int, r_int + 1):
		for dx in range(-r_int, r_int + 1):
			if dx == 0 and dy == 0:
				continue
			if float(dx * dx + dy * dy) <= r_sq:
				var c: Vector2i = center_cell + Vector2i(dx, dy)
				if tilemap.is_tile_breakable(c):
					tilemap.damageTileCoords(c, aoe_dmg)

func _tick_echo_fields(player, delta: float) -> void:
	var tilemap = player.tilemap
	if not tilemap:
		_echo_fields.clear()
		return
	for i in range(_echo_fields.size() - 1, -1, -1):
		var ef: Dictionary = _echo_fields[i]
		ef["timer"] = float(ef["timer"]) - delta
		if float(ef["timer"]) <= 0.0:
			ef["timer"] = 0.20
			ef["left"] = int(ef["left"]) - 1
			var c: Vector2i = ef["cell"]
			var rad: float = float(ef["rad"])
			var d: float = float(ef["dmg"])
			if tilemap.is_tile_breakable(c):
				tilemap.damageTileCoords(c, d)
			_apply_stasis_aoe(tilemap, c, rad, d * 0.75)
			_spawn_echo_pulse_ring(player, ef["pos"], rad * 14.0)
			if int(ef["left"]) <= 0:
				_echo_fields.remove_at(i)

func _pull_nearby_ores(player: Node2D, center_pos: Vector2, pull_px: float) -> void:
	var mine: Node = player.get_parent()
	if not is_instance_valid(mine):
		return
	var ld = mine.find_child("LootDrops", true, false)
	if not is_instance_valid(ld):
		return
	var p_pos: Vector2 = player.global_position
	var pull_sq: float = pull_px * pull_px
	for child in ld.get_children():
		if is_instance_valid(child) and (child is RigidBody2D):
			var body := child as RigidBody2D
			if body.global_position.distance_squared_to(center_pos) <= pull_sq:
				var to_player: Vector2 = (p_pos - body.global_position).normalized()
				body.linear_velocity = body.linear_velocity * 0.4 + to_player * 190.0

func _spawn_chrono_beam(player: Node2D, from_pos: Vector2, to_pos: Vector2, is_burst: bool) -> void:
	var parent: Node = player.get_parent() if player.get_parent() else player

	var outer := Line2D.new()
	outer.top_level = true
	outer.z_index = 49
	outer.width = 6.5 if is_burst else 4.0
	outer.default_color = Color(0.22, 0.92, 1.0, 0.75) if not is_burst else Color(1.0, 0.82, 0.22, 0.88)
	outer.add_point(from_pos)
	outer.add_point(to_pos)
	parent.add_child(outer)

	var core := Line2D.new()
	core.top_level = true
	core.z_index = 50
	core.width = 2.4 if is_burst else 1.6
	core.default_color = Color(1.0, 0.96, 0.72, 0.98)
	core.add_point(from_pos)
	core.add_point(to_pos)
	parent.add_child(core)

	var dur: float = 0.11 if is_burst else 0.065
	var tw = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "width", 11.0 if is_burst else 6.5, dur)
	tw.tween_property(outer, "modulate:a", 0.0, dur)
	tw.tween_property(core, "modulate:a", 0.0, dur)
	tw.set_parallel(false)
	tw.tween_callback(outer.queue_free)
	tw.tween_callback(core.queue_free)

func _spawn_clockwork_stasis_ring(player: Node2D, at_pos: Vector2, target_px: float) -> void:
	var parent: Node = player.get_parent() if player.get_parent() else player

	var dial := Node2D.new()
	dial.top_level = true
	dial.z_index = 51
	dial.global_position = at_pos
	dial.scale = Vector2(0.25, 0.25)

	var ring := Line2D.new()
	ring.width = 2.8
	ring.default_color = Color(1.0, 0.86, 0.28, 0.96)
	for i in range(25):
		var ang: float = float(i) * TAU / 24.0
		ring.add_point(Vector2(cos(ang), sin(ang)) * target_px)
	dial.add_child(ring)

	# 12 clockwork hour ticks + sweeping chrono hand
	for h in range(12):
		var ha: float = float(h) * TAU / 12.0
		var tick := Line2D.new()
		tick.width = 1.8 if (h % 3 == 0) else 1.1
		tick.default_color = Color(0.35, 0.96, 1.0, 0.92)
		var r_in: float = target_px * (0.74 if (h % 3 == 0) else 0.83)
		tick.add_point(Vector2(cos(ha), sin(ha)) * r_in)
		tick.add_point(Vector2(cos(ha), sin(ha)) * target_px * 0.97)
		dial.add_child(tick)

	var hand := Line2D.new()
	hand.width = 2.0
	hand.default_color = Color(1.0, 0.96, 0.65, 0.98)
	hand.add_point(Vector2.ZERO)
	hand.add_point(Vector2(0.0, -target_px * 0.72))
	dial.add_child(hand)

	parent.add_child(dial)

	var tw = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(dial, "scale", Vector2(1.05, 1.05), 0.22)
	tw.tween_property(hand, "rotation", TAU, 0.22)
	tw.tween_property(dial, "modulate:a", 0.0, 0.24)
	tw.set_parallel(false)
	tw.tween_callback(dial.queue_free)

func _spawn_echo_pulse_ring(player: Node2D, at_pos: Vector2, target_px: float) -> void:
	var parent: Node = player.get_parent() if player.get_parent() else player
	var ring := Line2D.new()
	ring.top_level = true
	ring.z_index = 50
	ring.global_position = at_pos
	ring.scale = Vector2(0.35, 0.35)
	ring.width = 2.0
	ring.default_color = Color(0.32, 0.95, 1.0, 0.85)
	for i in range(17):
		var ang: float = float(i) * TAU / 16.0
		ring.add_point(Vector2(cos(ang), sin(ang)) * target_px)
	parent.add_child(ring)

	var tw = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.0, 1.0), 0.16)
	tw.tween_property(ring, "modulate:a", 0.0, 0.16)
	tw.set_parallel(false)
	tw.tween_callback(ring.queue_free)

func _spawn_rewind_toast(player: Node2D, at_pos: Vector2, sec_gain: int) -> void:
	var parent: Node = player.get_parent() if player.get_parent() else player
	var holder := Node2D.new()
	holder.top_level = true
	holder.z_index = 60
	holder.global_position = at_pos
	var lbl := Label.new()
	lbl.text = "+%ds CHRONO" % sec_gain
	lbl.position = Vector2(-32.0, -8.0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.14, 1.0))
	lbl.add_theme_constant_override("outline_size", 3)
	holder.add_child(lbl)
	parent.add_child(holder)

	var tw = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "global_position", at_pos + Vector2(0.0, -22.0), 0.55)
	tw.tween_property(holder, "modulate:a", 0.0, 0.55)
	tw.set_parallel(false)
	tw.tween_callback(holder.queue_free)
