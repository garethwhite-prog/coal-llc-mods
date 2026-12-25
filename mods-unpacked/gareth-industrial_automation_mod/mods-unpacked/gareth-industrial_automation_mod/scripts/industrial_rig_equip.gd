extends EquipEffect

var rig_kind: String = "conveyor"
var rig_texture: Texture2D = null
var _ghost: Node2D = null
var _ghost_spr: Sprite2D = null
var _ghost_arrow: Label = null
var _belt_dir: int = 1
var _place_cd: float = 0.0

func start(player, item) -> void:
	if "tool" in player and player.tool:
		player.tool.visible = false
	_place_cd = 0.12

	# Default conveyor direction points toward X=0 (mine center / surface stockpile shaft)
	if is_instance_valid(player):
		_belt_dir = -1 if player.global_position.x > 32.0 else 1

	_ghost = Node2D.new()
	_ghost.name = "IndustrialPlacementGhost"
	_ghost.top_level = true
	_ghost.z_index = 90

	_ghost_spr = Sprite2D.new()
	_ghost_spr.texture = rig_texture if rig_texture != null else item.itemTexture
	_ghost_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ghost_spr.modulate = Color(0.45, 0.95, 1.0, 0.72)
	if _ghost_spr.texture:
		var target_px: float = 44.0 if rig_kind != "conveyor" else 36.0
		var sc: float = target_px / maxf(16.0, float(_ghost_spr.texture.get_width()))
		_ghost_spr.scale = Vector2(sc, sc)
	_ghost.add_child(_ghost_spr)

	_ghost_arrow = Label.new()
	_ghost_arrow.position = Vector2(-42.0, -36.0)
	_ghost_arrow.add_theme_font_size_override("font_size", 11)
	_ghost_arrow.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 0.95))
	_ghost.add_child(_ghost_arrow)

	if is_instance_valid(player) and player.get_parent():
		player.get_parent().add_child(_ghost)

func end(player) -> void:
	if "tool" in player and player.tool:
		player.tool.visible = true
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null

func physics_process(player, delta: float) -> void:
	if _place_cd > 0.0:
		_place_cd -= delta

	if not is_instance_valid(player):
		return

	var aim_pos: Vector2 = player.pointer_global_pos
	var to_aim: Vector2 = aim_pos - player.global_position
	if to_aim.length() > 128.0:
		aim_pos = player.global_position + to_aim.normalized() * 128.0
	var snapped := Vector2(round(aim_pos.x / 16.0) * 16.0, round(aim_pos.y / 16.0) * 16.0)

	if Input.is_action_just_pressed("rightMouseClick") or Input.is_action_just_pressed("toggle_use_item"):
		_belt_dir = -_belt_dir

	if is_instance_valid(_ghost):
		_ghost.global_position = snapped
		if is_instance_valid(_ghost_arrow):
			if rig_kind == "conveyor":
				_ghost_arrow.text = "CONVEYOR  >>>  [RMB Flip]" if _belt_dir > 0 else "[RMB Flip]  <<<  CONVEYOR"
			elif rig_kind == "furnace":
				_ghost_arrow.text = "[LMB] Deploy Blast Furnace"
			elif rig_kind == "thumper":
				_ghost_arrow.text = "[LMB] Deploy Seismic Thumper"
			else:
				_ghost_arrow.text = "[LMB] Deploy Quantum Pylon"

	if _place_cd <= 0.0 and Input.is_action_just_pressed("useItem"):
		_place_cd = 0.22
		var owned_count: int = _get_owned_rig_count(player)
		var ctrl = Engine.get_main_loop().root.get_node_or_null("IndustrialAutomationController")
		if is_instance_valid(ctrl) and ctrl.has_method("deploy_rig"):
			ctrl.deploy_rig(rig_kind, snapped, maxi(1, owned_count), _belt_dir, rig_texture)

func _get_owned_rig_count(player) -> int:
	if not ("inventory" in player) or not player.inventory or not ("items" in player.inventory):
		return 1
	var target_id: String = "ind_" + rig_kind
	for inv_item in player.inventory.items:
		if inv_item and ("item" in inv_item) and inv_item.item:
			if target_id in str(inv_item.item.itemID):
				return maxi(1, int(inv_item.count))
	return 1
