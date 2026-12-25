class_name ControllerSettingsUI
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-controller_support_mod/helpers/ControllerConfig.gd")

static func build_controller_tab(settings: Node) -> void:
	if not is_instance_valid(settings) or not ("tab_container" in settings):
		return
	var tc = settings.tab_container
	if tc.has_node("Controller"):
		return
	CFG.ensure_loaded()

	var tab := PanelContainer.new()
	tab.name = "Controller"

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	tab.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Twin-Stick Controller & Steam Deck Support"
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(0.45, 0.90, 1.0)
	vbox.add_child(title)

	var pads: Array[int] = Input.get_connected_joypads()
	var pad_lbl := Label.new()
	if pads.is_empty():
		pad_lbl.text = "Detected Controller: None connected yet (plug in Xbox / PlayStation / Steam Deck gamepad anytime)"
		pad_lbl.modulate = Color(0.95, 0.80, 0.45)
	else:
		pad_lbl.text = "Detected Controller: %s (Active)" % Input.get_joy_name(pads[0])
		pad_lbl.modulate = Color(0.55, 1.0, 0.65)
	pad_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(pad_lbl)

	var en_chk := CheckButton.new()
	en_chk.text = "Enable Twin-Stick Controller & Viewport Virtual Cursor Engine"
	en_chk.button_pressed = CFG.enabled
	en_chk.toggled.connect(func(v: bool):
		CFG.enabled = v
		CFG.save_config()
	)
	vbox.add_child(en_chk)

	var aa_chk := CheckButton.new()
	aa_chk.text = "Smart Block & Ore Aim-Assist (Snaps Right Stick onto Nearest Breakable Tile)"
	aa_chk.button_pressed = CFG.aim_assist
	aa_chk.toggled.connect(func(v: bool):
		CFG.aim_assist = v
		CFG.save_config()
	)
	vbox.add_child(aa_chk)

	var pr_chk := CheckButton.new()
	pr_chk.text = "Show Live On-Screen Controller Button Prompt Bar"
	pr_chk.button_pressed = CFG.show_prompts
	pr_chk.toggled.connect(func(v: bool):
		CFG.show_prompts = v
		CFG.save_config()
	)
	vbox.add_child(pr_chk)

	var glyph_row := HBoxContainer.new()
	glyph_row.add_theme_constant_override("separation", 12)
	vbox.add_child(glyph_row)

	var gl_lbl := Label.new()
	gl_lbl.text = "Button Prompt Glyph Style:"
	gl_lbl.custom_minimum_size = Vector2(220, 0)
	glyph_row.add_child(gl_lbl)

	var gl_opt := OptionButton.new()
	gl_opt.add_item("Xbox (A / B / X / Y / LB / RB / RT)", 0)
	gl_opt.add_item("PlayStation (Cross / Circle / Square / Triangle / L1 / R1 / R2)", 1)
	gl_opt.add_item("Steam Deck (A / B / X / Y / L1 / R1 / R2)", 2)
	gl_opt.selected = CFG.glyph_style
	gl_opt.item_selected.connect(func(idx: int):
		CFG.glyph_style = idx
		CFG.save_config()
	)
	glyph_row.add_child(gl_opt)

	_add_slider(vbox, "Menu Virtual Cursor Speed:", 300.0, 1500.0, 25.0, CFG.cursor_speed, "%.0f px/s", func(v: float):
		CFG.cursor_speed = v
		CFG.save_config()
	)
	_add_slider(vbox, "Analog Stick Deadzone:", 0.05, 0.35, 0.01, CFG.deadzone, "%.2f", func(v: float):
		CFG.deadzone = v
		CFG.save_config()
	)
	_add_slider(vbox, "Twin-Stick Mining Reach Scale:", 0.40, 1.30, 0.05, CFG.aim_reach_scale, "%.2fx", func(v: float):
		CFG.aim_reach_scale = v
		CFG.save_config()
	)

	tc.add_child(tab)

static func _add_slider(parent: VBoxContainer, label_txt: String, min_v: float, max_v: float, step_v: float, init_v: float, fmt: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(220, 0)
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sl)

	var val := Label.new()
	val.custom_minimum_size = Vector2(72, 0)
	val.text = fmt % init_v
	row.add_child(val)

	sl.value_changed.connect(func(v: float):
		val.text = fmt % v
		cb.call(v)
	)
