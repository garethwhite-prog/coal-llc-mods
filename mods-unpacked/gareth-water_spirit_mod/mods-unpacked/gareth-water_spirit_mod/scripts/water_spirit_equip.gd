class_name WaterSpiritEquipEffect
extends EquipEffect

@export var element_type: String = "water"
@export var orbit_radius: float = 48.0
@export var rotation_speed: float = 12.0
@export var brush_radius: int = 1
@export var base_damage: float = 100.0
@export var tier_index: int = 1

var held_item_texture: Texture2D = null

func _get_node_name() -> String:
	match element_type:
		"fire":
			return "ActiveFireSpirit"
		"poison":
			return "ActivePoisonSpirit"
		_:
			return "ActiveWaterSpirit"

func start(_player, item):
	if item and item.itemTexture:
		held_item_texture = item.itemTexture

func end(_player):
	# Persistent companion pattern: hotbar swapping leaves active spirits orbiting
	pass

func physics_process(player, _delta):
	if not player:
		return

	if Input.is_action_just_pressed("useItem") or Input.is_action_just_pressed("toggle_use_item"):
		var node_name := _get_node_name()
		var existing = player.get_node_or_null(node_name)
		if existing and is_instance_valid(existing):
			var same_tier: bool = ("tier_index" in existing) and int(existing.tier_index) == tier_index
			existing.queue_free()
			if not same_tier:
				_spawn_spirit(player, node_name)
		else:
			_spawn_spirit(player, node_name)

func _spawn_spirit(player, node_name: String) -> void:
	var spirit_script = load("res://mods-unpacked/gareth-water_spirit_mod/scripts/water_spirit_node.gd")
	var spirit = Node2D.new()
	spirit.name = node_name
	spirit.set_script(spirit_script)
	spirit.element_type = element_type
	spirit.orbit_radius = orbit_radius
	spirit.rotation_speed = rotation_speed
	spirit.brush_radius = brush_radius
	spirit.base_damage = base_damage
	spirit.tier_index = tier_index
	spirit.player = player
	spirit.fairy_texture = held_item_texture
	if "tilemap" in player:
		spirit.tilemap = player.tilemap

	player.call_deferred("add_child", spirit)
