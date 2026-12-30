class_name HeavyTurretEntity
extends Node2D

const FIRE_INTERVAL: float = 0.32
const BASE_DAMAGE: float = 40.0
const BOOM_SFX := preload("res://assets/sound/sound effects/box_1.wav")
const BASE_TEX_PATH := "res://mods-unpacked/gareth-heavy_turrets_mod/assets/turret_base.png"
const HEAD_TEX_PATH := "res://mods-unpacked/gareth-heavy_turrets_mod/assets/turret_head.png"

static var _cached_base_tex: Texture2D = null
static var _cached_head_tex: Texture2D = null

var fire_timer: float = 0.0
var base_sprite: Sprite2D
var head_sprite: Sprite2D
var audio_player: AudioStreamPlayer2D
var tilemap = null

var target_angle: float = 0.0
var recoil_offset: float = 0.0
var flash_timer: float = 0.0
var last_target_local: Vector2 = Vector2.ZERO
var has_lock: bool = false
var lock_local: Vector2 = Vector2.ZERO

static func _load_tex(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var buf := FileAccess.get_file_as_bytes(path)
		if buf.size() > 0:
			var img := Image.new()
			if img.load_png_from_buffer(buf) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	z_index = 25
	if _cached_base_tex == null:
		_cached_base_tex = _load_tex(BASE_TEX_PATH)
	if _cached_head_tex == null:
		_cached_head_tex = _load_tex(HEAD_TEX_PATH)

	# Armored tripod base chassis (64x64 scaled cleanly to ~26x26px world size)
	base_sprite = Sprite2D.new()
	base_sprite.name = "TurretBase"
	if _cached_base_tex != null:
		base_sprite.texture = _cached_base_tex
		base_sprite.scale = Vector2(0.42, 0.42)
		base_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(base_sprite)

	# Rotating twin-barrel turret head mounted on pedestal
	head_sprite = Sprite2D.new()
	head_sprite.name = "TurretHead"
	head_sprite.position = Vector2(0.0, -3.0)
	if _cached_head_tex != null:
		head_sprite.texture = _cached_head_tex
		head_sprite.scale = Vector2(0.40, 0.40)
		head_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif ResourceLoader.exists("res://assets/Equipment/vehicles/tank_turret.png"):
		head_sprite.texture = load("res://assets/Equipment/vehicles/tank_turret.png")
	add_child(head_sprite)

	audio_player = AudioStreamPlayer2D.new()
	audio_player.stream = BOOM_SFX
	audio_player.pitch_scale = 1.45
	audio_player.volume_db = -6.0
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

func _process(delta: float) -> void:
	if is_instance_valid(head_sprite):
		head_sprite.rotation = lerp_angle(head_sprite.rotation, target_angle, clampf(delta * 18.0, 0.0, 1.0))
		head_sprite.flip_v = absf(wrapf(head_sprite.rotation, -PI, PI)) > (PI * 0.5)
		if recoil_offset > 0.01:
			recoil_offset = maxf(0.0, recoil_offset - delta * 26.0)
			head_sprite.position = Vector2(0.0, -3.0) - Vector2.from_angle(head_sprite.rotation) * recoil_offset
		else:
			head_sprite.position = Vector2(0.0, -3.0)

	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		queue_redraw()
	elif has_lock:
		queue_redraw()

func _draw() -> void:
	var muzzle_origin := Vector2(0.0, -3.0) + Vector2.from_angle(head_sprite.rotation if is_instance_valid(head_sprite) else target_angle) * 12.0
	if has_lock:
		draw_line(muzzle_origin, lock_local, Color(1.0, 0.25, 0.15, 0.22), 1.0, true)

	if flash_timer > 0.0:
		var a: float = clampf(flash_timer / 0.14, 0.0, 1.0)
		# Glowing outer kinetic tracer + hot white-gold core
		draw_line(muzzle_origin, last_target_local, Color(1.0, 0.55, 0.12, 0.65 * a), 4.0 * a, true)
		draw_line(muzzle_origin, last_target_local, Color(1.0, 0.96, 0.78, 0.95 * a), 1.6 * a, true)
		# Muzzle burst
		draw_circle(muzzle_origin, 5.5 * a, Color(1.0, 0.85, 0.35, 0.9 * a))
		draw_circle(muzzle_origin, 2.8 * a, Color(1.0, 1.0, 0.95, a))
		# Impact spark flash on target block
		draw_circle(last_target_local, 7.5 * a, Color(1.0, 0.5, 0.1, 0.7 * a))
		draw_circle(last_target_local, 3.8 * a, Color(1.0, 0.95, 0.7, 0.95 * a))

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

	for r in range(1, 15):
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

	has_lock = found
	if found:
		var target_world: Vector2 = tilemap.map_to_local(best_target)
		var delta_vec: Vector2 = target_world - (global_position + Vector2(0.0, -3.0))
		target_angle = delta_vec.angle()
		lock_local = to_local(target_world)
		last_target_local = lock_local
		recoil_offset = 3.5
		flash_timer = 0.14

		var shot_dmg: float = BASE_DAMAGE
		if Game and ("player" in Game) and is_instance_valid(Game.player) and ("pickaxe_strength" in Game.player):
			shot_dmg = maxf(shot_dmg, float(Game.player.pickaxe_strength) * 1.2)
		if Gvars and ("passives" in Gvars) and Gvars.passives:
			shot_dmg *= (1.0 + float(Gvars.passives.employee_miner_damage))
		if tilemap.has_method("damageTileCoords"):
			tilemap.damageTileCoords(best_target, shot_dmg)
		if is_instance_valid(audio_player):
			audio_player.play()
		queue_redraw()
