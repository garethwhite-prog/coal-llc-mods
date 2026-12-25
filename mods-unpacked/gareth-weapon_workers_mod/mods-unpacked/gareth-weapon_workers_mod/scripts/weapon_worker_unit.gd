extends Node2D

const HEAD_TEX := preload("res://assets/NPCs/Player/playerSheet_Head.png")
const TORSO_TEX := preload("res://assets/NPCs/Player/playerSheet_Torso.png")
const LEGS_TEX := preload("res://assets/NPCs/Player/playerSheet_Legs.png")

static var _wep_tex_cache: Dictionary = {}
static var _wings_tex_cache: Texture2D = null
static var _wings_checked: bool = false

var worker_def: Dictionary = {}
var stacked_count: int = 1
var tilemap: TileMapManager = null

var _velocity: Vector2 = Vector2.ZERO
var _attack_timer: float = 0.25
var _move_dir: float = 1.0
var _wander_timer: float = 0.0
var _fx_lines: Array = []
var _wep_sprite: Sprite2D = null
var _cached_player: Node2D = null

func _ready() -> void:
	z_index = 6
	_move_dir = -1.0 if randf() < 0.5 else 1.0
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

func _build_visuals() -> void:
	var root_spr := Node2D.new()
	root_spr.name = "Visuals"
	add_child(root_spr)

	var rank_idx: int = int(worker_def.get("rank", 0))
	var tint: Color = worker_def.get("color", Color.WHITE)

	if bool(worker_def.get("winged", false)):
		var w_tex: Texture2D = _resolve_wings_texture()
		if w_tex:
			var w := Sprite2D.new()
			w.texture = w_tex
			w.position = Vector2(0, -14)
			w.scale = Vector2(1.15, 1.15)
			root_spr.add_child(w)

	_add_part(root_spr, LEGS_TEX, 0, Color.WHITE)
	_add_part(root_spr, TORSO_TEX, rank_idx % 4, tint)
	_add_part(root_spr, HEAD_TEX, rank_idx % 4, Color.WHITE)

	var wep_tex: Texture2D = _load_tex_safe(str(worker_def.get("tex", "")))
	if wep_tex:
		_wep_sprite = Sprite2D.new()
		_wep_sprite.texture = wep_tex
		_wep_sprite.position = Vector2(9, -10)
		_wep_sprite.scale = Vector2(0.85, 0.85)
		root_spr.add_child(_wep_sprite)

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
	var is_winged: bool = bool(worker_def.get("winged", false))
	var player: Node2D = _find_player()

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.4, 2.8)
		if is_instance_valid(player) and global_position.distance_to(player.global_position) > 200.0:
			_move_dir = 1.0 if player.global_position.x > global_position.x else -1.0
		else:
			_move_dir = -1.0 if randf() < 0.5 else 1.0

	if is_winged:
		var hover_target := Vector2(global_position.x + _move_dir * 48.0, -48.0)
		if is_instance_valid(player):
			hover_target = player.global_position + Vector2(_move_dir * randf_range(30.0, 105.0), randf_range(-62.0, -18.0))
		global_position = global_position.lerp(hover_target, minf(1.0, delta * 2.8))
	else:
		# Warp down into the player's active shaft if left far behind on the surface
		if is_instance_valid(player) and global_position.distance_to(player.global_position) > 320.0:
			global_position = player.global_position + Vector2(randf_range(-44.0, 44.0), -18.0)
			_velocity = Vector2.ZERO
		else:
			var on_floor: bool = false
			if is_instance_valid(tilemap):
				on_floor = tilemap.is_tile_collision_pos(global_position + Vector2(0.0, 2.0))
			elif global_position.y >= -46.0:
				on_floor = true

			if not on_floor:
				_velocity.y = minf(220.0, _velocity.y + 420.0 * delta)
			else:
				_velocity.y = 0.0
				if randf() < 0.03:
					_velocity.y = -135.0
			_velocity.x = 64.0 * _move_dir
			var next_pos: Vector2 = global_position + _velocity * delta
			if is_instance_valid(tilemap) and tilemap.is_tile_collision_pos(next_pos + Vector2(_move_dir * 7.0, -6.0)):
				_move_dir = -_move_dir
				_velocity.x = 0.0
			global_position += _velocity * delta

	var vis: Node = get_node_or_null("Visuals")
	if vis:
		vis.scale.x = _move_dir

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = maxf(0.14, float(worker_def.get("rate", 0.8)))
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

	# Keep high-rank Weapon Workers relevant into deep late-game strata (Uranium / Moonstone / Onyx)
	var player_scale: float = 1.0
	if is_instance_valid(player) and ("pickaxe_strength" in player):
		var p_str: float = maxf(1.0, float(player.pickaxe_strength))
		var rank_share: float = 0.06 if rank_idx == 0 else (0.18 if rank_idx == 1 else (0.45 if rank_idx == 2 else (1.10 if rank_idx == 3 else 2.50)))
		var scaled_floor: float = p_str * rank_share
		if scaled_floor > base_dmg:
			player_scale = scaled_floor / maxf(1.0, base_dmg)

	return base_dmg * player_scale * float(stacked_count) * emp_mult

func _perform_weapon_strike(player: Node2D) -> void:
	var aoe: int = int(worker_def.get("aoe", 2))
	var total_dmg: float = _compute_scaled_damage(player)
	var style: String = str(worker_def.get("style", "melee"))
	var col: Color = worker_def.get("color", Color.WHITE)

	var reach_px: float = 56.0 if style == "melee" else 184.0
	var target_world: Vector2 = global_position + Vector2(_move_dir * randf_range(20.0, reach_px), randf_range(-16.0, 72.0))
	if is_instance_valid(player):
		target_world = player.global_position + Vector2(randf_range(-reach_px, reach_px), randf_range(-12.0, 96.0))

	var center_tile := Vector2i(int(floor(target_world.x / 16.0)), int(floor(target_world.y / 16.0)))
	var r: int = maxi(1, mini(aoe, 6))
	var hit_any: bool = false
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var tc := Vector2i(center_tile.x + dx, center_tile.y + dy)
				if is_instance_valid(tilemap):
					if tilemap.is_tile_breakable(tc):
						tilemap.damageTileCoords(tc, total_dmg)
						hit_any = true
				else:
					var tile_world := Vector2(float(tc.x) * 16.0 + 8.0, float(tc.y) * 16.0 + 8.0)
					Bus.DamageTile.emit(tile_world, total_dmg)
					hit_any = true

	if _wep_sprite and is_instance_valid(_wep_sprite):
		_wep_sprite.rotation = _move_dir * 0.45

	if hit_any and style != "melee":
		_fx_lines.append({
			"from": to_local(global_position + Vector2(0, -10)),
			"to": to_local(target_world),
			"color": col,
			"ttl": 0.16
		})
		queue_redraw()

func _draw() -> void:
	for fx in _fx_lines:
		var c: Color = fx["color"]
		c.a = clampf(float(fx["ttl"]) / 0.16, 0.0, 1.0)
		draw_line(fx["from"], fx["to"], c, 2.5)
		draw_circle(fx["to"], 5.0, c)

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
