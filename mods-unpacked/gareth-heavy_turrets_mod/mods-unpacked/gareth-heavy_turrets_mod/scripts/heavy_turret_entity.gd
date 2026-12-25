class_name HeavyTurretEntity
extends Node2D

const FIRE_INTERVAL: float = 0.35
const BASE_DAMAGE: float = 40.0
const BOOM_SFX := preload("res://assets/sound/sound effects/box_1.wav")

var fire_timer: float = 0.0
var sprite: Sprite2D
var audio_player: AudioStreamPlayer2D
var tilemap = null

func _ready() -> void:
	sprite = Sprite2D.new()
	if ResourceLoader.exists("res://assets/Equipment/vehicles/tank_turret.png"):
		sprite.texture = load("res://assets/Equipment/vehicles/tank_turret.png")
	add_child(sprite)

	audio_player = AudioStreamPlayer2D.new()
	audio_player.stream = BOOM_SFX
	audio_player.pitch_scale = 1.4
	audio_player.max_distance = 220.0
	add_child(audio_player)

	_resolve_tilemap()

func _resolve_tilemap() -> void:
	var tree = get_tree()
	if tree and tree.root:
		var p = tree.root.find_child("Player", true, false)
		if p and ("tilemap" in p) and p.tilemap:
			tilemap = p.tilemap
			return
		var tm = tree.root.find_child("TileMapManager", true, false)
		if tm:
			tilemap = tm

func _physics_process(delta: float) -> void:
	fire_timer += delta
	if fire_timer >= FIRE_INTERVAL:
		fire_timer = 0.0
		_acquire_and_fire()

func _acquire_and_fire() -> void:
	if not is_instance_valid(tilemap):
		_resolve_tilemap()
		if not is_instance_valid(tilemap):
			return

	var center: Vector2i = tilemap.local_to_map(global_position)
	var best_target: Vector2i = Vector2i.ZERO
	var found: bool = false

	for r in range(1, 14):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if abs(dx) != r and abs(dy) != r:
					continue
				var check_pos: Vector2i = center + Vector2i(dx, dy)
				if tilemap.has_method("is_tile_breakable") and tilemap.is_tile_breakable(check_pos):
					best_target = check_pos
					found = true
					break
			if found:
				break
		if found:
			break

	if found:
		var target_world: Vector2 = tilemap.map_to_local(best_target)
		sprite.rotation = (target_world - global_position).angle()
		var shot_dmg: float = BASE_DAMAGE
		if Game and ("player" in Game) and is_instance_valid(Game.player) and ("pickaxe_strength" in Game.player):
			shot_dmg = maxf(shot_dmg, float(Game.player.pickaxe_strength) * 1.2)
		if Gvars and ("passives" in Gvars) and Gvars.passives:
			shot_dmg *= (1.0 + float(Gvars.passives.employee_miner_damage))
		if tilemap.has_method("damageTileCoords"):
			tilemap.damageTileCoords(best_target, shot_dmg)
		if is_instance_valid(audio_player):
			audio_player.play()
