extends Node2D

const HEAD_TEX := preload("res://assets/NPCs/Player/playerSheet_Head.png")
const TORSO_TEX := preload("res://assets/NPCs/Player/playerSheet_Torso.png")
const LEGS_TEX := preload("res://assets/NPCs/Player/playerSheet_Legs.png")

static var _wep_tex_cache: Dictionary = {}
static var _wings_tex_cache: Texture2D = null
static var _wings_checked: bool = false

var worker_def: Dictionary = {}
var stacked_count: float = 1.0
var total_type_count: int = 1
var tilemap: TileMapManager = null

var _velocity: Vector2 = Vector2.ZERO
var _attack_timer: float = 0.25
var _move_dir: float = 1.0
var _wander_timer: float = 0.0
var _hover_phase: float = 0.0
var _fx_lines: Array = []
var _wep_sprite: Sprite2D = null
var _cached_player: Node2D = null

func _ready() -> void:
	z_index = 18
	_move_dir = -1.0 if randf() < 0.5 else 1.0
	_hover_phase = randf() * TAU
	_build_visuals()

static func _load_tex_safe(tex_path: String) -> Texture2D:
	if tex_path.is_empty():
		return null
	if _wep_tex_cache.has(tex_path):
		return _wep_tex_cache[tex_path]
	if ResourceLoader.exists(tex_path):
		var res = load(tex_path)
		if res is Texture2D:
			_wep_tex_cache[tex_path] = res
			return res
	if FileAccess.file_exists(tex_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(tex_path)
		if bytes.size() > 8:
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				var tex := ImageTexture.create_from_image(img)
				_wep_tex_cache[tex_path] = tex
				return tex
	return null

func _resolve_wings_texture() -> Texture2D:
	if _wings_checked:
		return _wings_tex_cache
	_wings_checked = true
	if ResourceLoader.exists("res://scenes/Interfaces/Management/employee_level_icon_2.tscn"):
		var packed: PackedScene = load("res://scenes/Interfaces/Management/employee_level_icon_2.tscn")
		if packed:
			var inst: Node = packed.instantiate()
			if inst:
				var wings_node: Node = inst.find_child("Wings", true, false)
				if wings_node and ("texture" in wings_node):
					_wings_tex_cache = wings_node.texture
				inst.free()
	return _wings_tex_cache

func _get_overcharge_tier() -> int:
	if stacked_count >= 100.0:
		return 4
	if stacked_count >= 20.0:
		return 3
	if stacked_count >= 5.0:
		return 2
	if stacked_count > 1.05:
		return 1
	return 0

func _build_visuals() -> void:
	var root_spr := Node2D.new()
	root_spr.name = "Visuals"
	var oc_tier: int = _get_overcharge_tier()
	var unit_scale: float = 1.25 + float(oc_tier) * 0.12
	root_spr.scale = Vector2(unit_scale, unit_scale)
	add_child(root_spr)

	var rank_idx: int = int(worker_def.get("rank", 0))
	var tint: Color = worker_def.get("color", Color.WHITE)

	if bool(worker_def.get("winged", false)) or oc_tier >= 1:
		var w_tex: Texture2D = _resolve_wings_texture()
		if w_tex:
			var w := Sprite2D.new()
			w.texture = w_tex
			w.modulate = tint.lightened(0.25)
			w.position = Vector2(0, -14)
			w.scale = Vector2(1.2, 1.2)
			root_spr.add_child(w)

	_add_part(root_spr, LEGS_TEX, 0, Color.WHITE)
	_add_part(root_spr, TORSO_TEX, rank_idx % 4, tint)
	_add_part(root_spr, HEAD_TEX, rank_idx % 4, Color.WHITE)

	var wep_tex: Texture2D = _load_tex_safe(str(worker_def.get("tex", "")))
	if wep_tex:
		_wep_sprite = Sprite2D.new()
		_wep_sprite.texture = wep_tex
		_wep_sprite.position = Vector2(10, -10)
		_wep_sprite.scale = Vector2(1.0, 1.0)
		root_spr.add_child(_wep_sprite)

	# Show a crisp floating power badge when stacked past 10 workers!
	if stacked_count > 1.05:
		var badge := Label.new()
		badge.text = "x%.0f" % stacked_count
		badge.position = Vector2(-14.0, -34.0)
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_color", tint.lightened(0.35))
		badge.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		badge.add_theme_constant_override("outline_size", 3)
		add_child(badge)

func _add_part(parent: Node2D, sheet: Texture2D, col: int, tint: Color) -> void:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(float(col * 16), 0.0, 16.0, 16.0)
	var s := Sprite2D.new()
	s.texture = at
	s.position = Vector2(0, -8)
	s.modulate = tint
	parent.add_child(s)

func _physics_process(delta: float) -> void:
	var player: Node2D = _find_player()
	_hover_phase += delta * 3.2

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.2, 2.5)
		if is_instance_valid(player) and global_position.distance_to(player.global_position) > 160.0:
			_move_dir = 1.0 if player.global_position.x > global_position.x else -1.0
		else:
			_move_dir = -1.0 if randf() < 0.5 else 1.0

	# All Weapon Workers escort the player smoothly (hovering wingman style so they NEVER get stuck or fall off-map!)
	var is_winged: bool = bool(worker_def.get("winged", false))
	var hover_y: float = -48.0 if is_winged else -22.0
	var bob: float = sin(_hover_phase) * 7.0
	var hover_target := Vector2(global_position.x + _move_dir * 40.0, hover_y + bob)
	if is_instance_valid(player):
		var spread_x: float = _move_dir * (38.0 + float(get_instance_id() % 7) * 12.0)
		hover_target = player.global_position + Vector2(spread_x, hover_y + bob)
		if global_position.distance_to(player.global_position) > 360.0:
			global_position = hover_target
	global_position = global_position.lerp(hover_target, minf(1.0, delta * 3.2))

	var vis: Node = get_node_or_null("Visuals")
	if vis:
		var sc_mag: float = absf(vis.scale.y)
		vis.scale.x = sc_mag * _move_dir

	# Overcharge stacks also boost fire rate slightly (capped cleanly at 0.14s to protect FPS!)
	var base_rate: float = float(worker_def.get("rate", 0.8))
	var oc_speed: float = 1.0 + minf(0.65, log(maxf(1.0, stacked_count)) * 0.15)
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = maxf(0.14, base_rate / oc_speed)
		_perform_weapon_strike(player)

	if not _fx_lines.is_empty():
		for i in range(_fx_lines.size() - 1, -1, -1):
			_fx_lines[i]["ttl"] -= delta
			if _fx_lines[i]["ttl"] <= 0.0:
				_fx_lines.remove_at(i)
	queue_redraw()

func _compute_scaled_damage(player: Node2D) -> float:
	var base_dmg: float = float(worker_def.get("dmg", 25.0))
	var rank_idx: int = int(worker_def.get("rank", 0))
	var emp_mult: float = 1.0
	if Gvars and ("passives" in Gvars) and Gvars.passives:
		emp_mult += float(Gvars.passives.employee_miner_damage)

	# Overcharge bonus: powering up past 10 workers grants +15% extra bonus per stack tier!
	var oc_bonus: float = 1.0 + float(_get_overcharge_tier()) * 0.15

	var player_scale: float = 1.0
	if is_instance_valid(player) and ("pickaxe_strength" in player):
		var p_str: float = maxf(1.0, float(player.pickaxe_strength))
		var rank_share: float = 0.08 if rank_idx == 0 else (0.22 if rank_idx == 1 else (0.55 if rank_idx == 2 else (1.25 if rank_idx == 3 else 2.80)))
		var scaled_floor: float = p_str * rank_share
		if scaled_floor > base_dmg:
			player_scale = scaled_floor / maxf(1.0, base_dmg)

	return base_dmg * player_scale * stacked_count * oc_bonus * emp_mult

func _find_nearby_breakable_target(origin: Vector2, reach_px: float) -> Vector2:
	if not is_instance_valid(tilemap):
		return origin + Vector2(_move_dir * 40.0, 48.0)
	var center_t := Vector2i(int(floor(origin.x / 16.0)), int(floor(origin.y / 16.0)))
	var max_r: int = clampi(int(reach_px / 16.0), 3, 12)
	for _attempt in range(14):
		var dx: int = randi_range(-max_r, max_r)
		var dy: int = randi_range(-2, max_r)
		var tc := Vector2i(center_t.x + dx, center_t.y + dy)
		if tilemap.is_tile_breakable(tc):
			return Vector2(float(tc.x) * 16.0 + 8.0, float(tc.y) * 16.0 + 8.0)
	return Vector2.INF

func _perform_weapon_strike(player: Node2D) -> void:
	var aoe: int = mini(6, int(worker_def.get("aoe", 2)) + (1 if _get_overcharge_tier() >= 2 else 0))
	var total_dmg: float = _compute_scaled_damage(player)
	var style: String = str(worker_def.get("style", "melee"))
	var col: Color = worker_def.get("color", Color.WHITE)

	var reach_px: float = 88.0 if style == "melee" else 192.0
	var search_origin: Vector2 = player.global_position if is_instance_valid(player) else global_position
	var target_world: Vector2 = _find_nearby_breakable_target(search_origin, reach_px)
	if target_world == Vector2.INF:
		return

	var center_tile := Vector2i(int(floor(target_world.x / 16.0)), int(floor(target_world.y / 16.0)))
	var r: int = maxi(1, aoe)
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var tc := Vector2i(center_tile.x + dx, center_tile.y + dy)
				if is_instance_valid(tilemap):
					if tilemap.is_tile_breakable(tc):
						tilemap.damageTileCoords(tc, total_dmg)
				else:
					var tile_world := Vector2(float(tc.x) * 16.0 + 8.0, float(tc.y) * 16.0 + 8.0)
					Bus.DamageTile.emit(tile_world, total_dmg)

	if _wep_sprite and is_instance_valid(_wep_sprite):
		_wep_sprite.rotation = _move_dir * 0.45

	# Always render bright glowing beam/orb impact FX so you clearly see Weapon Workers blasting rock!
	_fx_lines.append({
		"from": to_local(global_position + Vector2(0, -10)),
		"to": to_local(target_world),
		"color": col,
		"ttl": 0.22
	})

func _draw() -> void:
	var col_aura: Color = worker_def.get("color", Color(1.0, 0.9, 0.3))
	var aura_r: float = 11.0 + float(_get_overcharge_tier()) * 3.0
	draw_arc(Vector2(0.0, -10.0), aura_r, 0.0, TAU, 20, Color(col_aura.r, col_aura.g, col_aura.b, 0.55), 1.8, true)

	for fx in _fx_lines:
		var c: Color = fx["color"]
		var alpha: float = clampf(float(fx["ttl"]) / 0.22, 0.0, 1.0)
		var outer := Color(c.r, c.g, c.b, alpha * 0.45)
		var core := Color(minf(1.0, c.r + 0.35), minf(1.0, c.g + 0.35), minf(1.0, c.b + 0.35), alpha)
		draw_line(fx["from"], fx["to"], outer, 6.5, true)
		draw_line(fx["from"], fx["to"], core, 2.5, true)
		draw_circle(fx["to"], 8.0 * alpha, outer)
		draw_circle(fx["to"], 4.0 * alpha, core)

func _find_player() -> Node2D:
	if is_instance_valid(_cached_player):
		return _cached_player
	if Game and ("current_node" in Game) and is_instance_valid(Game.current_node):
		var p: Node = Game.current_node.get_node_or_null("Player")
		if p is Node2D:
			_cached_player = p as Node2D
			return _cached_player
	var tree: SceneTree = get_tree()
	if not tree:
		return null
	var players: Array = tree.get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		_cached_player = players[0]
		return _cached_player
	return null
