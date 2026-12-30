class_name WaterSpiritNode
extends Node2D

var element_type: String = "water"
var orbit_radius: float = 48.0
var rotation_speed: float = 12.0
var brush_radius: int = 1
var base_damage: float = 100.0
var tier_index: int = 1
var fairy_texture: Texture2D = null

var tilemap = null
var player = null
var current_rotation: float = 0.0
var apply_timer: float = 0.0
var bob_time: float = 0.0

var centre: Node2D
var orb: Sprite2D
var trail_1: Sprite2D
var trail_2: Sprite2D

func _get_trail_color() -> Color:
	match element_type:
		"fire":
			return Color(1.0, 0.45, 0.12, 0.50)
		"poison":
			return Color(0.28, 1.0, 0.35, 0.50)
		_:
			return Color(0.15, 0.72, 1.0, 0.45)

func _ready() -> void:
	z_index = 50
	# Stagger starting phase so Water, Fire, and Poison spirits orbit in a clean 120-degree triad!
	if element_type == "fire":
		current_rotation = TAU / 3.0
	elif element_type == "poison":
		current_rotation = (TAU * 2.0) / 3.0

	centre = Node2D.new()
	centre.name = "Centre"
	centre.rotation = current_rotation
	add_child(centre)

	var use_texture = fairy_texture
	if not use_texture:
		use_texture = load("res://assets/Equipment/kicks/kick_04_sapphire.png")

	# Normalize 64x64 HD fairy sprite to ~24px crisp world size (or keep 1.4x if small fallback)
	var base_sc: float = 0.38 if (use_texture != null and use_texture.get_width() >= 48) else 1.4

	orb = Sprite2D.new()
	orb.name = "Orb"
	orb.texture = use_texture
	orb.scale = Vector2(base_sc, base_sc)
	orb.position = Vector2(orbit_radius, 0.0)
	orb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	centre.add_child(orb)

	var tcol := _get_trail_color()
	trail_1 = Sprite2D.new()
	trail_1.name = "Trail1"
	trail_1.texture = use_texture
	trail_1.modulate = tcol
	trail_1.scale = Vector2(base_sc * 0.72, base_sc * 0.72)
	trail_1.position = Vector2(orbit_radius * 0.96, -10.0)
	trail_1.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	centre.add_child(trail_1)

	trail_2 = Sprite2D.new()
	trail_2.name = "Trail2"
	trail_2.texture = use_texture
	trail_2.modulate = Color(tcol.r, tcol.g, tcol.b, tcol.a * 0.45)
	trail_2.scale = Vector2(base_sc * 0.48, base_sc * 0.48)
	trail_2.position = Vector2(orbit_radius * 0.90, -19.0)
	trail_2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	centre.add_child(trail_2)

	_resolve_tilemap()

func _resolve_tilemap() -> void:
	if player and ("tilemap" in player) and player.tilemap:
		tilemap = player.tilemap
		return
	var tree = get_tree()
	if tree:
		var p = tree.get_first_node_in_group("player")
		if p and ("tilemap" in p) and p.tilemap:
			tilemap = p.tilemap
			return
		if Game and ("current_node" in Game) and Game.current_node:
			if "tilemap" in Game.current_node and Game.current_node.tilemap:
				tilemap = Game.current_node.tilemap

func _compute_elemental_damage() -> float:
	var dmg: float = base_damage
	if is_instance_valid(player) and ("pickaxe_strength" in player):
		dmg = maxf(dmg, float(player.pickaxe_strength) * (0.35 + 0.08 * float(tier_index)))
	if Gvars and ("passives" in Gvars) and Gvars.passives:
		var pas = Gvars.passives
		if element_type == "fire" and ("fire_damage" in pas):
			dmg *= (1.0 + maxf(0.0, float(pas.fire_damage)))
		elif element_type == "poison" and ("poison_damage" in pas):
			dmg *= (1.0 + maxf(0.0, float(pas.poison_damage)))
	return dmg

func _physics_process(delta: float) -> void:
	current_rotation += rotation_speed * delta
	bob_time += delta * 6.0
	if centre:
		centre.rotation = current_rotation
	if orb:
		# Keep the cute spirit upright while orbiting!
		orb.rotation = -current_rotation + sin(bob_time) * 0.14
	if trail_1:
		trail_1.rotation = -current_rotation
	if trail_2:
		trail_2.rotation = -current_rotation

	if not is_instance_valid(tilemap):
		_resolve_tilemap()
		if not is_instance_valid(tilemap):
			return

	apply_timer += delta
	var interval: float = 0.05 if element_type == "water" else 0.10
	if apply_timer < interval:
		return
	apply_timer = 0.0

	if not orb:
		return
	var orb_pos: Vector2 = orb.global_position
	if not tilemap.has_method("local_to_map"):
		return
	var center_tile: Vector2i = tilemap.local_to_map(orb_pos)
	var r2: int = brush_radius * brush_radius

	if element_type == "fire":
		var dmg: float = _compute_elemental_damage()
		var ticks: int = 5 + int(tier_index / 3)
		if tilemap.has_method("burn_tile_coords"):
			for dx in range(-brush_radius, brush_radius + 1):
				for dy in range(-brush_radius, brush_radius + 1):
					if (dx * dx + dy * dy) <= r2:
						tilemap.burn_tile_coords(center_tile + Vector2i(dx, dy), dmg, ticks)
		elif tilemap.has_method("burn_tile"):
			tilemap.burn_tile(orb_pos, dmg, ticks)
	elif element_type == "poison":
		var dmg: float = _compute_elemental_damage()
		var ticks: int = 6 + int(tier_index / 2)
		if tilemap.has_method("poison_tile_coords"):
			for dx in range(-brush_radius, brush_radius + 1):
				for dy in range(-brush_radius, brush_radius + 1):
					if (dx * dx + dy * dy) <= r2:
						tilemap.poison_tile_coords(center_tile + Vector2i(dx, dy), dmg, ticks)
		elif tilemap.has_method("poison_tile"):
			tilemap.poison_tile(orb_pos, dmg, ticks)
	else:
		if tilemap.has_method("wet_tile_coords"):
			for dx in range(-brush_radius, brush_radius + 1):
				for dy in range(-brush_radius, brush_radius + 1):
					if (dx * dx + dy * dy) <= r2:
						tilemap.wet_tile_coords(center_tile + Vector2i(dx, dy))
		elif tilemap.has_method("wet_tile"):
			tilemap.wet_tile(orb_pos)
