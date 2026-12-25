extends Node

const CFG := preload("res://mods-unpacked/gareth-controller_support_mod/helpers/ControllerConfig.gd")

var _joypad_active: bool = false
var _last_aim_dir: Vector2 = Vector2.RIGHT
var _cursor_pos: Vector2 = Vector2(640.0, 360.0)
var _cursor_initialized: bool = false
var _last_real_mouse: Vector2 = Vector2.ZERO
var _ignore_next_mouse_motion: bool = false

var _prev_a: bool = false
var _prev_b: bool = false
var _prev_x: bool = false
var _prev_y: bool = false
var _prev_lb: bool = false
var _prev_rb: bool = false
var _prev_rt: bool = false
var _prev_lt: bool = false
var _prev_start: bool = false
var _prev_back: bool = false
var _prev_dup: bool = false
var _prev_ddown: bool = false
var _prev_dleft: bool = false
var _prev_dright: bool = false

var _hud_layer: CanvasLayer = null
var _reticle_node: Node2D = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null
var _menu_cursor: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	CFG.ensure_loaded()
	_ensure_joypad_bindings()
	_build_overlay()
	set_process(true)
	set_process_input(true)

func _ensure_joypad_bindings() -> void:
	# Ensure all core InputMap actions have clean Xbox/PlayStation/Steam Deck bindings
	_bind_joy_axis("moveLeft", JOY_AXIS_LEFT_X, -1.0)
	_bind_joy_axis("moveRight", JOY_AXIS_LEFT_X, 1.0)
	_bind_joy_axis("moveUp", JOY_AXIS_LEFT_Y, -1.0)
	_bind_joy_axis("moveDown", JOY_AXIS_LEFT_Y, 1.0)
	_bind_joy_axis("faceLeft", JOY_AXIS_RIGHT_X, -1.0)
	_bind_joy_axis("faceRight", JOY_AXIS_RIGHT_X, 1.0)
	_bind_joy_axis("faceUp", JOY_AXIS_RIGHT_Y, -1.0)
	_bind_joy_axis("faceDown", JOY_AXIS_RIGHT_Y, 1.0)
	_bind_joy_btn("jump", JOY_BUTTON_A)
	_bind_joy_btn("sprint", JOY_BUTTON_LEFT_STICK)
	_bind_joy_btn("interact", JOY_BUTTON_X)
	_bind_joy_btn("inventory", JOY_BUTTON_Y)
	_bind_joy_btn("previous_item", JOY_BUTTON_LEFT_SHOULDER)
	_bind_joy_btn("next_item", JOY_BUTTON_RIGHT_SHOULDER)
	_bind_joy_btn("ui_tab_left", JOY_BUTTON_LEFT_SHOULDER)
	_bind_joy_btn("ui_tab_right", JOY_BUTTON_RIGHT_SHOULDER)
	_bind_joy_btn("ui_go_back", JOY_BUTTON_B)
	_bind_joy_btn("menu", JOY_BUTTON_START)
	_bind_joy_axis("useItem", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_bind_joy_axis("rightMouseClick", JOY_AXIS_TRIGGER_LEFT, 1.0)

func _bind_joy_btn(action: String, btn: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = btn
	InputMap.action_add_event(action, jb)

func _bind_joy_axis(action: String, axis: int, val: float) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and (ev as InputEventJoypadMotion).axis == axis and signf((ev as InputEventJoypadMotion).axis_value) == signf(val):
			return
	var jm := InputEventJoypadMotion.new()
	jm.axis = axis
	jm.axis_value = val
	InputMap.action_add_event(action, jm)

func _build_overlay() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ControllerSupportLayer"
	_hud_layer.layer = 95
	add_child(_hud_layer)

	# Glowing menu virtual cursor indicator
	_menu_cursor = Control.new()
	_menu_cursor.name = "VirtualMenuCursor"
	_menu_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_cursor.visible = false
	_menu_cursor.draw.connect(_draw_menu_cursor)
	_hud_layer.add_child(_menu_cursor)

	# Sleek bottom-center controller glyph bar (visible only while gamepad is active)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	center.offset_top = -38.0
	center.offset_bottom = -6.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.86)
	sb.border_color = Color(0.82, 0.65, 0.30, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	_prompt_panel.add_theme_stylebox_override("panel", sb)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 12)
	_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78, 1.0))
	_prompt_panel.add_child(_prompt_label)
	center.add_child(_prompt_panel)

func _draw_menu_cursor() -> void:
	if not is_instance_valid(_menu_cursor):
		return
	_menu_cursor.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color(1.0, 0.85, 0.35, 0.95), 2.5, true)
	_menu_cursor.draw_circle(Vector2.ZERO, 3.0, Color(0.35, 0.95, 1.0, 1.0))

func _input(event: InputEvent) -> void:
	if not CFG.enabled:
		return
	if event is InputEventJoypadButton and event.pressed:
		_set_joypad_mode(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > CFG.deadzone + 0.08:
		_set_joypad_mode(true)
	elif event is InputEventMouseMotion:
		if _ignore_next_mouse_motion:
			_ignore_next_mouse_motion = false
			return
		var mm := event as InputEventMouseMotion
		if mm.relative.length_squared() > 16.0:
			_set_joypad_mode(false)

func _set_joypad_mode(active: bool) -> void:
	if _joypad_active == active:
		return
	_joypad_active = active
	if Gvars and ("using_joypad" in Gvars):
		Gvars.using_joypad = active
	if not active:
		if is_instance_valid(_menu_cursor):
			_menu_cursor.visible = false
		if is_instance_valid(_prompt_panel):
			_prompt_panel.visible = false

func _get_active_joy_id() -> int:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return -1
	return pads[0]

func _read_stick(joy_id: int, ax_x: int, ax_y: int) -> Vector2:
	var raw := Vector2(Input.get_joy_axis(joy_id, ax_x), Input.get_joy_axis(joy_id, ax_y))
	var mag: float = raw.length()
	if mag <= CFG.deadzone:
		return Vector2.ZERO
	var scaled: float = clampf((mag - CFG.deadzone) / (1.0 - CFG.deadzone), 0.0, 1.0)
	# Smooth quadratic response curve for pinpoint precision + fast sweeps
	return raw.normalized() * (scaled * (0.45 + 0.55 * scaled))

func _is_in_active_mine_gameplay() -> bool:
	if get_tree().paused:
		return false
	if not Game or not ("current_node" in Game) or not is_instance_valid(Game.current_node):
		return false
	if not (Game.current_node is MineRegion):
		return false
	# Check if Inventory or Pause or Settings menu is currently visible over the mine
	var gui = Game.current_node.get_node_or_null("GUICanvasLayer")
	if is_instance_valid(gui):
		var inv = gui.get_node_or_null("Inventory")
		if is_instance_valid(inv) and inv.visible:
			return false
	return true

func _process(delta: float) -> void:
	if not CFG.enabled or not _joypad_active:
		return
	var joy_id: int = _get_active_joy_id()
	if joy_id < 0:
		return

	var vp: Viewport = get_viewport()
	if not vp:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if not _cursor_initialized:
		_cursor_pos = vp.get_mouse_position()
		_cursor_initialized = true

	var in_mine: bool = _is_in_active_mine_gameplay()
	var l_stick: Vector2 = _read_stick(joy_id, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var r_stick: Vector2 = _read_stick(joy_id, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)

	# Update HUD prompt text
	if is_instance_valid(_prompt_panel) and is_instance_valid(_prompt_label):
		_prompt_panel.visible = CFG.show_prompts
		if CFG.show_prompts:
			if in_mine:
				_prompt_label.text = "L-Stick: Move  |  R-Stick: Smart Aim  |  %s: Mine/Fire  |  %s: Alt  |  %s: Jump  |  %s/%s: Tool  |  %s: Inv  |  D-Up/Dn: Zoom" % [
					CFG.get_glyph("RT"), CFG.get_glyph("LT"), CFG.get_glyph("A"),
					CFG.get_glyph("LB"), CFG.get_glyph("RB"), CFG.get_glyph("Y")
				]
			else:
				_prompt_label.text = "Stick: Move Cursor  |  %s: Click/Buy  |  %s: Right-Click/Bulk  |  %s/%s: Tabs  |  %s: Back" % [
					CFG.get_glyph("A"), CFG.get_glyph("X"), CFG.get_glyph("LB"), CFG.get_glyph("RB"), CFG.get_glyph("B")
				]

	# Read gamepad buttons
	var btn_a: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_A)
	var btn_b: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_B)
	var btn_x: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_X)
	var btn_dup: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_DPAD_UP)
	var btn_ddown: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_DPAD_DOWN)
	var btn_back: bool = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_BACK)

	if in_mine:
		if is_instance_valid(_menu_cursor):
			_menu_cursor.visible = false
		_process_mine_twinstick(vp, vp_size, r_stick, btn_dup, btn_ddown, btn_back)
	else:
		_process_menu_cursor(vp, vp_size, delta, l_stick, r_stick, btn_a, btn_x, btn_b)

	_prev_a = btn_a
	_prev_b = btn_b
	_prev_x = btn_x
	_prev_dup = btn_dup
	_prev_ddown = btn_ddown
	_prev_back = btn_back

func _process_mine_twinstick(vp: Viewport, vp_size: Vector2, r_stick: Vector2, btn_dup: bool, btn_ddown: bool, btn_back: bool) -> void:
	var mine: Node = Game.current_node
	var player = mine.get_node_or_null("Player")
	if not is_instance_valid(player) or not (player is Node2D):
		return

	# D-Pad Up / Down smooth camera zoom
	if btn_dup and not _prev_dup and Gvars and Gvars.settings:
		Gvars.settings.zoom_level = minf(12.0, float(Gvars.settings.zoom_level) + 0.35)
	if btn_ddown and not _prev_ddown and Gvars and Gvars.settings:
		Gvars.settings.zoom_level = maxf(0.4, float(Gvars.settings.zoom_level) - 0.35)

	# Back/Select triggers Emergency Deposit F6 if installed
	if btn_back and not _prev_back:
		var ev_k := InputEventKey.new()
		ev_k.keycode = KEY_F6
		ev_k.physical_keycode = KEY_F6
		ev_k.pressed = true
		Input.parse_input_event(ev_k)

	# Twin-Stick Radial Smart-Aiming
	if r_stick.length_squared() > 0.01:
		_last_aim_dir = r_stick.normalized()

	var reach: float = 64.0
	if "tool_distance" in player:
		reach = clampf(float(player.tool_distance) * CFG.aim_reach_scale, 36.0, 180.0)
	var mag_factor: float = clampf(r_stick.length(), 0.45, 1.0)
	var desired_world: Vector2 = (player as Node2D).global_position + Vector2(0.0, -6.0) + _last_aim_dir * (reach * mag_factor)

	# Smart Block/Ore Aim-Assist: gently snap to nearest breakable tile along the stick vector
	if CFG.aim_assist:
		var tm = mine.get_node_or_null("TileMapManager")
		if is_instance_valid(tm) and tm.has_method("is_tile_breakable"):
			var snapped: Vector2 = _find_aim_assist_tile(tm, (player as Node2D).global_position + Vector2(0.0, -6.0), _last_aim_dir, reach)
			if snapped != Vector2.INF:
				desired_world = snapped

	# Sync BOTH vanilla controller_pointer AND viewport mouse position so ALL modded & vanilla weapons aim seamlessly!
	if "controller_pointer" in player and is_instance_valid(player.controller_pointer):
		player.controller_pointer.global_position = desired_world
	if "pointer_global_pos" in player:
		player.pointer_global_pos = desired_world
	if "pointer_pos" in player:
		player.pointer_pos = desired_world - (player as Node2D).global_position

	var screen_pt: Vector2 = vp.get_canvas_transform() * desired_world
	screen_pt.x = clampf(screen_pt.x, 4.0, vp_size.x - 4.0)
	screen_pt.y = clampf(screen_pt.y, 4.0, vp_size.y - 4.0)
	_cursor_pos = screen_pt
	_ignore_next_mouse_motion = true
	vp.warp_mouse(screen_pt)

func _find_aim_assist_tile(tm: Node, origin: Vector2, dir: Vector2, max_reach: float) -> Vector2:
	var best_world := Vector2.INF
	var best_score: float = 999999.0
	var steps: int = int(ceil(max_reach / 12.0))
	var perp := Vector2(-dir.y, dir.x)
	for s in range(1, steps + 1):
		var dist: float = float(s) * 12.0
		var center_p: Vector2 = origin + dir * dist
		for lateral in [0.0, -14.0, 14.0]:
			var probe: Vector2 = center_p + perp * lateral
			var tc := Vector2i(int(floor(probe.x / 16.0)), int(floor(probe.y / 16.0)))
			if tm.is_tile_breakable(tc):
				var tile_center := Vector2(float(tc.x) * 16.0 + 8.0, float(tc.y) * 16.0 + 8.0)
				var score: float = dist + absf(lateral) * 1.6
				if score < best_score:
					best_score = score
					best_world = tile_center
		if best_world != Vector2.INF:
			return best_world
	return best_world

func _process_menu_cursor(vp: Viewport, vp_size: Vector2, delta: float, l_stick: Vector2, r_stick: Vector2, btn_a: bool, btn_x: bool, btn_b: bool) -> void:
	var move_vec: Vector2 = r_stick if r_stick.length_squared() >= l_stick.length_squared() else l_stick
	if move_vec.length_squared() > 0.0001:
		_cursor_pos += move_vec * CFG.cursor_speed * delta
		_cursor_pos.x = clampf(_cursor_pos.x, 4.0, vp_size.x - 4.0)
		_cursor_pos.y = clampf(_cursor_pos.y, 4.0, vp_size.y - 4.0)
		_ignore_next_mouse_motion = true
		vp.warp_mouse(_cursor_pos)

	if is_instance_valid(_menu_cursor):
		_menu_cursor.visible = true
		_menu_cursor.position = _cursor_pos
		_menu_cursor.queue_redraw()

	# A = Left Mouse Click
	if btn_a != _prev_a:
		_emit_mouse_btn(MOUSE_BUTTON_LEFT, btn_a)
	# X = Right Mouse Click (Bulk Buy in Equipment Shop / Weapon Workers!)
	if btn_x != _prev_x:
		_emit_mouse_btn(MOUSE_BUTTON_RIGHT, btn_x)
	# B = Escape / Close modal
	if btn_b and not _prev_b:
		var ev_esc := InputEventKey.new()
		ev_esc.keycode = KEY_ESCAPE
		ev_esc.physical_keycode = KEY_ESCAPE
		ev_esc.pressed = true
		Input.parse_input_event(ev_esc)

func _emit_mouse_btn(btn_idx: int, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = btn_idx
	mb.pressed = pressed
	mb.position = _cursor_pos
	mb.global_position = _cursor_pos
	Input.parse_input_event(mb)
