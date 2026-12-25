class_name VisualSettingsUI
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualConfig.gd")

static func build_graphics_tab(settings: Node) -> void:
	if not is_instance_valid(settings) or not ("tab_container" in settings):
		return
	var tc = settings.tab_container
	if tc.has_node("Graphics"):
		return

	CFG.ensure_loaded()

	var tab := PanelContainer.new()
	tab.name = "Graphics"

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Coal LLC Remastered v2.5 — Full HD UI, Sprites & GPU Overhaul"
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(0.45, 0.90, 1.0)
	vbox.add_child(title)

	var gpu_name: String = RenderingServer.get_video_adapter_name()
	if gpu_name.is_empty():
		gpu_name = "Hardware GPU"
	var hw_lbl := Label.new()
	hw_lbl.text = "Active GPU: %s  |  Vulkan Forward+ HDR Pipeline (Live Preview)" % gpu_name
	hw_lbl.modulate = Color(0.70, 0.95, 0.72)
	hw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(hw_lbl)

	# Quality Preset row
	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 12)
	vbox.add_child(preset_row)

	var preset_lbl := Label.new()
	preset_lbl.text = "Graphics Quality Preset:"
	preset_lbl.custom_minimum_size = Vector2(210, 0)
	preset_row.add_child(preset_lbl)

	var preset_opt := OptionButton.new()
	preset_opt.add_item("Ultra (Full RTX GPU Overhaul)", 0)
	preset_opt.add_item("High (Balanced Cinematics)", 1)
	preset_opt.add_item("Crisp HD (Bright & Clean)", 2)
	preset_opt.add_item("Vanilla Off (Original Look)", 3)
	preset_opt.selected = CFG.preset
	preset_row.add_child(preset_opt)

	# FPS Cap & VSync row
	var fps_row := HBoxContainer.new()
	fps_row.add_theme_constant_override("separation", 12)
	vbox.add_child(fps_row)

	var fps_lbl := Label.new()
	fps_lbl.text = "Max Frame Rate (FPS):"
	fps_lbl.custom_minimum_size = Vector2(210, 0)
	fps_row.add_child(fps_lbl)

	var fps_opt := OptionButton.new()
	for i in range(CFG.FPS_OPTIONS.size()):
		fps_opt.add_item(str(CFG.FPS_OPTIONS[i]["label"]), i)
	fps_opt.selected = CFG.get_fps_index()
	fps_opt.item_selected.connect(func(idx: int):
		if idx >= 0 and idx < CFG.FPS_OPTIONS.size():
			CFG.fps_cap = int(CFG.FPS_OPTIONS[idx]["value"])
			CFG.save_config()
			CFG.notify_controller()
	)
	fps_row.add_child(fps_opt)

	var vsync_chk := CheckButton.new()
	vsync_chk.text = "VSync"
	vsync_chk.button_pressed = CFG.vsync
	vsync_chk.toggled.connect(func(pressed: bool):
		CFG.vsync = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	fps_row.add_child(vsync_chk)

	vbox.add_child(HSeparator.new())

	# Sliders
	var bloom_slider := _add_slider_row(vbox, "HDR Bloom & Gem Glow:", 0.0, 1.5, 0.05, CFG.bloom_intensity, func(val: float):
		CFG.bloom_intensity = val
		CFG.save_config()
		CFG.notify_controller()
	)
	var atmo_slider := _add_slider_row(vbox, "Depth Strata Atmosphere:", 0.0, 1.0, 0.05, CFG.atmosphere_strength, func(val: float):
		CFG.atmosphere_strength = val
		CFG.save_config()
		CFG.notify_controller()
	)
	var vig_slider := _add_slider_row(vbox, "Cavern Shadow Vignette:", 0.0, 1.0, 0.05, CFG.vignette_strength, func(val: float):
		CFG.vignette_strength = val
		CFG.save_config()
		CFG.notify_controller()
	)
	var sat_slider := _add_slider_row(vbox, "Color Vibrance:", 0.7, 1.5, 0.02, CFG.saturation, func(val: float):
		CFG.saturation = val
		CFG.save_config()
		CFG.notify_controller()
	)

	vbox.add_child(HSeparator.new())

	# GPU Feature Toggles
	var headlamp_chk := CheckButton.new()
	headlamp_chk.text = "Dynamic Miner Headlamp & Flashlight Cone (PointLight2D + Shader)"
	headlamp_chk.button_pressed = CFG.headlamp_enabled
	headlamp_chk.toggled.connect(func(pressed: bool):
		CFG.headlamp_enabled = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(headlamp_chk)

	var particles_chk := CheckButton.new()
	particles_chk.text = "GPU Compute Atmospheric Particles (Cave Motes, Embers & Abyss Starlight)"
	particles_chk.button_pressed = CFG.particles_enabled
	particles_chk.toggled.connect(func(pressed: bool):
		CFG.particles_enabled = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(particles_chk)

	var shock_chk := CheckButton.new()
	shock_chk.text = "GPU Explosion Shockwave Ripples & Dynamic Blast Flash"
	shock_chk.button_pressed = CFG.shockwaves_enabled
	shock_chk.toggled.connect(func(pressed: bool):
		CFG.shockwaves_enabled = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(shock_chk)

	var hd_ui_chk := CheckButton.new()
	hd_ui_chk.text = "Remastered Dark-Gold HD UI Theme & GPU HD-2D Icon Shader (Shop, HUD, Org Chart)"
	hd_ui_chk.button_pressed = CFG.hd_ui_enabled
	hd_ui_chk.toggled.connect(func(pressed: bool):
		CFG.hd_ui_enabled = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(hd_ui_chk)

	var hd_art_chk := CheckButton.new()
	hd_art_chk.text = "HD Remastered Main Menu, Forged-Iron Logo, Surface Props & Sky Panorama"
	hd_art_chk.button_pressed = CFG.hd_art_enabled
	hd_art_chk.toggled.connect(func(pressed: bool):
		CFG.hd_art_enabled = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(hd_art_chk)

	var hd_tile_chk := CheckButton.new()
	hd_tile_chk.text = "HD-2D TileMap 3D Bevel Relief & Crystalline Ore Shimmer Shader (GPU)"
	hd_tile_chk.button_pressed = CFG.hd_tilemap_shader
	hd_tile_chk.toggled.connect(func(pressed: bool):
		CFG.hd_tilemap_shader = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(hd_tile_chk)

	var sharp_chk := CheckButton.new()
	sharp_chk.text = "HD-2D Crisp Ore Micro-Sharpening"
	sharp_chk.button_pressed = CFG.sharp_pixel_aa
	sharp_chk.toggled.connect(func(pressed: bool):
		CFG.sharp_pixel_aa = pressed
		CFG.save_config()
		CFG.notify_controller()
	)
	vbox.add_child(sharp_chk)

	# Sync controls when preset changes
	preset_opt.item_selected.connect(func(idx: int):
		CFG.apply_preset(idx, true)
		bloom_slider.set_value_no_signal(CFG.bloom_intensity)
		atmo_slider.set_value_no_signal(CFG.atmosphere_strength)
		vig_slider.set_value_no_signal(CFG.vignette_strength)
		sat_slider.set_value_no_signal(CFG.saturation)
		headlamp_chk.set_pressed_no_signal(CFG.headlamp_enabled)
		particles_chk.set_pressed_no_signal(CFG.particles_enabled)
		shock_chk.set_pressed_no_signal(CFG.shockwaves_enabled)
		hd_ui_chk.set_pressed_no_signal(CFG.hd_ui_enabled)
		hd_art_chk.set_pressed_no_signal(CFG.hd_art_enabled)
		hd_tile_chk.set_pressed_no_signal(CFG.hd_tilemap_shader)
		sharp_chk.set_pressed_no_signal(CFG.sharp_pixel_aa)
		fps_opt.selected = CFG.get_fps_index()
	)

	tc.add_child(tab)

static func _add_slider_row(parent: VBoxContainer, label_text: String, min_v: float, max_v: float, step_v: float, init_v: float, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(210, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = init_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 0)
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(56, 0)
	val_lbl.text = "%d%%" % int(round(init_v * 100.0))
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v)
	)
	return slider
