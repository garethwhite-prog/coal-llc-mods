class_name VisualMenuOverhaul
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualConfig.gd")
const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")

static func apply_to_scene(node: Node, mote_tex: Texture2D) -> void:
	if not is_instance_valid(node):
		return
	var enable_hd: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
	var nname: String = str(node.name)
	if nname == "MainMenu":
		_apply_main_menu(node, enable_hd, mote_tex)
	elif nname == "EndOfDayOverlay2":
		_apply_end_of_day(node, enable_hd)

static func _toggle_vanilla_bg_layers(bg_ctrl: Control, show_vanilla: bool) -> void:
	for child in bg_ctrl.get_children():
		if child.name == "RemasteredHDBackground" or child.name == "RemasteredBGVignette" or child.name == "RemasteredMenuEmbers":
			continue
		if child is TextureRect:
			child.visible = show_vanilla

static func _ensure_hd_bg(bg_ctrl: Control, dim_alpha: float, add_embers: bool, mote_tex: Texture2D) -> void:
	var bg_tex: Texture2D = ASSETS.get_texture("main_menu_hd_bg.jpg")
	if bg_tex == null:
		return

	var hd_bg = bg_ctrl.get_node_or_null("RemasteredHDBackground")
	if not is_instance_valid(hd_bg):
		hd_bg = TextureRect.new()
		hd_bg.name = "RemasteredHDBackground"
		hd_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		hd_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hd_bg.texture = bg_tex
		hd_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hd_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hd_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		bg_ctrl.add_child(hd_bg)
		bg_ctrl.move_child(hd_bg, 0)
	hd_bg.visible = true

	var vig = bg_ctrl.get_node_or_null("RemasteredBGVignette")
	if not is_instance_valid(vig):
		vig = ColorRect.new()
		vig.name = "RemasteredBGVignette"
		vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vig.color = Color(0.04, 0.05, 0.08, dim_alpha)
		bg_ctrl.add_child(vig)
		bg_ctrl.move_child(vig, 1)
	vig.color = Color(0.04, 0.05, 0.08, dim_alpha)
	vig.visible = true

	if add_embers and mote_tex != null:
		var embers = bg_ctrl.get_node_or_null("RemasteredMenuEmbers")
		if not is_instance_valid(embers):
			embers = GPUParticles2D.new()
			embers.name = "RemasteredMenuEmbers"
			embers.amount = 55
			embers.lifetime = 5.5
			embers.preprocess = 2.0
			embers.texture = mote_tex
			embers.position = Vector2(640.0, 520.0)
			var mat := ParticleProcessMaterial.new()
			mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			mat.emission_box_extents = Vector3(680.0, 340.0, 1.0)
			mat.direction = Vector3(0.15, -1.0, 0.0)
			mat.spread = 35.0
			mat.initial_velocity_min = 8.0
			mat.initial_velocity_max = 24.0
			mat.gravity = Vector3(0.0, -5.0, 0.0)
			mat.scale_min = 0.14
			mat.scale_max = 0.34
			mat.color = Color(1.0, 0.82, 0.42, 0.55)
			embers.process_material = mat
			bg_ctrl.add_child(embers)
		embers.visible = CFG.particles_enabled
		embers.emitting = CFG.particles_enabled

static func _apply_main_menu(menu: Node, enable_hd: bool, mote_tex: Texture2D) -> void:
	var bg_ctrl = menu.get_node_or_null("Control")
	if is_instance_valid(bg_ctrl) and bg_ctrl is Control:
		if enable_hd:
			_toggle_vanilla_bg_layers(bg_ctrl, false)
			_ensure_hd_bg(bg_ctrl, 0.24, true, mote_tex)
		else:
			_toggle_vanilla_bg_layers(bg_ctrl, true)
			for nm in ["RemasteredHDBackground", "RemasteredBGVignette", "RemasteredMenuEmbers"]:
				var n = bg_ctrl.get_node_or_null(nm)
				if is_instance_valid(n):
					n.visible = false

	# Upgrade Title Logo
	var mms = menu.get_node_or_null("MainMenuScreen")
	if is_instance_valid(mms):
		var title_tr = mms.get_node_or_null("TextureRect")
		if is_instance_valid(title_tr) and title_tr is TextureRect:
			if not title_tr.has_meta("vanilla_title_tex"):
				title_tr.set_meta("vanilla_title_tex", title_tr.texture)
				title_tr.set_meta("vanilla_title_filter", title_tr.texture_filter)
			if enable_hd:
				var hd_logo: Texture2D = ASSETS.get_texture("coal_llc_logo_hd.png")
				if hd_logo != null:
					title_tr.texture = hd_logo
					title_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
					title_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					title_tr.custom_minimum_size = Vector2(0, 235)
			else:
				title_tr.texture = title_tr.get_meta("vanilla_title_tex")
				title_tr.texture_filter = int(title_tr.get_meta("vanilla_title_filter"))
				title_tr.custom_minimum_size = Vector2.ZERO

		# Sleek Forged-Slate & Burnished-Gold Button Styling
		var btn_grid = mms.get_node_or_null("MainMenuButtons")
		if is_instance_valid(btn_grid):
			_style_menu_buttons(btn_grid, enable_hd)

	# Cleanly re-center mod_manager_mod's HangingTitlePlaque if present (fixes right-side overlap)
	var plaque = menu.get_node_or_null("HangingTitlePlaque")
	if is_instance_valid(plaque):
		if enable_hd:
			plaque.visible = false
		else:
			plaque.visible = true

	# Add crisp centered Remastered subtitle badge under the HD logo
	var badge = menu.get_node_or_null("RemasteredTitleSubtitle")
	if enable_hd:
		if not is_instance_valid(badge):
			badge = CenterContainer.new()
			badge.name = "RemasteredTitleSubtitle"
			badge.set_anchors_preset(Control.PRESET_TOP_WIDE)
			badge.offset_top = 366.0
			badge.offset_bottom = 398.0
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var pill := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.08, 0.10, 0.15, 0.84)
			sb.border_color = Color(0.84, 0.65, 0.28, 0.92)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(12)
			sb.content_margin_left = 18.0
			sb.content_margin_right = 18.0
			sb.content_margin_top = 4.0
			sb.content_margin_bottom = 4.0
			pill.add_theme_stylebox_override("panel", sb)

			var lbl := Label.new()
			lbl.text = "COAL LLC 2.0  •  NEXT-GEN SEQUEL EDITION"
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52, 1.0))
			pill.add_child(lbl)
			badge.add_child(pill)
			menu.add_child(badge)
		badge.visible = true
	elif is_instance_valid(badge):
		badge.visible = false

static func _apply_end_of_day(eod: Node, enable_hd: bool) -> void:
	var bg_ctrl = eod.get_node_or_null("Control")
	if is_instance_valid(bg_ctrl) and bg_ctrl is Control:
		if enable_hd:
			_toggle_vanilla_bg_layers(bg_ctrl, false)
			_ensure_hd_bg(bg_ctrl, 0.42, false, null)
		else:
			_toggle_vanilla_bg_layers(bg_ctrl, true)
			for nm in ["RemasteredHDBackground", "RemasteredBGVignette"]:
				var n = bg_ctrl.get_node_or_null(nm)
				if is_instance_valid(n):
					n.visible = false

static func _style_menu_buttons(btn_grid: Node, enable_hd: bool) -> void:
	var sb_normal := StyleBoxFlat.new()
	sb_normal.bg_color = Color(0.09, 0.11, 0.16, 0.88)
	sb_normal.border_color = Color(0.76, 0.58, 0.26, 0.90)
	sb_normal.set_border_width_all(2)
	sb_normal.set_corner_radius_all(8)
	sb_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb_normal.shadow_size = 6
	sb_normal.content_margin_left = 16.0
	sb_normal.content_margin_right = 16.0
	sb_normal.content_margin_top = 6.0
	sb_normal.content_margin_bottom = 6.0

	var sb_hover := sb_normal.duplicate()
	sb_hover.bg_color = Color(0.16, 0.20, 0.29, 0.95)
	sb_hover.border_color = Color(1.0, 0.84, 0.40, 1.0)
	sb_hover.shadow_color = Color(1.0, 0.78, 0.30, 0.35)
	sb_hover.shadow_size = 10

	var sb_pressed := sb_normal.duplicate()
	sb_pressed.bg_color = Color(0.24, 0.18, 0.10, 0.96)
	sb_pressed.border_color = Color(1.0, 0.90, 0.55, 1.0)

	for child in btn_grid.get_children():
		if child is Button:
			var b := child as Button
			if enable_hd:
				b.add_theme_stylebox_override("normal", sb_normal)
				b.add_theme_stylebox_override("hover", sb_hover)
				b.add_theme_stylebox_override("pressed", sb_pressed)
				b.add_theme_stylebox_override("focus", sb_hover)
				b.add_theme_color_override("font_color", Color(0.96, 0.93, 0.85, 1.0))
				b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.72, 1.0))
				b.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.52, 1.0))
			else:
				b.remove_theme_stylebox_override("normal")
				b.remove_theme_stylebox_override("hover")
				b.remove_theme_stylebox_override("pressed")
				b.remove_theme_stylebox_override("focus")
				b.remove_theme_color_override("font_color")
				b.remove_theme_color_override("font_hover_color")
				b.remove_theme_color_override("font_pressed_color")

static func apply_mine_sky_panorama(mine: Node) -> void:
	if not is_instance_valid(mine):
		return
	var pb = mine.get_node_or_null("ParallaxBackground")
	if not is_instance_valid(pb):
		return
	var enable_hd: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
	var sky_tex: Texture2D = ASSETS.get_texture("sky_panorama_hd.jpg") if enable_hd else null

	# Hide flat MS-Paint sky/cloud/distant-hill parallax layers (including Bg7-skyhigher!) while preserving foreground grass/bushes
	var replace_nodes: Array[String] = [
		"Parallax2D8", "Parallax2D7", "Parallax2D6", "Parallax2D5", "Parallax2D4", "Parallax2D3", "Parallax2D2"
	]
	for pname in replace_nodes:
		var pn = pb.get_node_or_null(pname)
		if is_instance_valid(pn) and pn is CanvasItem:
			pn.visible = (not enable_hd) or (sky_tex == null)

	var hd_layer = pb.get_node_or_null("RemasteredHDSkyParallax")
	if enable_hd and sky_tex != null:
		if not is_instance_valid(hd_layer):
			hd_layer = Parallax2D.new()
			hd_layer.name = "RemasteredHDSkyParallax"
			# Lock vertical scroll to 1.0 (matching vanilla Bg7-sky) so painted horizon stays 100% flush with y=0 grass on all maps!
			hd_layer.scroll_scale = Vector2(0.12, 1.0)
			hd_layer.repeat_size = Vector2(2048.0, 0.0)
			hd_layer.repeat_times = 6
			hd_layer.z_index = 0

			# Deep sunlit zenith sky cap above the panorama so max zoom-out never shows a dark void
			var zenith := ColorRect.new()
			zenith.name = "ZenithSkyCap"
			zenith.color = Color(0.24, 0.46, 0.74, 1.0)
			zenith.position = Vector2(-1200.0, -3200.0)
			zenith.size = Vector2(2400.0, 2600.0)
			hd_layer.add_child(zenith)

			# Earth apron below horizon so repeating Bg9 blue stone never peeks between y=-30..+40
			var apron := ColorRect.new()
			apron.name = "HorizonApron"
			apron.color = Color(0.13, 0.16, 0.12, 1.0)
			apron.position = Vector2(-1200.0, -24.0)
			apron.size = Vector2(2400.0, 110.0)
			hd_layer.add_child(apron)

			var spr := Sprite2D.new()
			spr.name = "HDSkySprite"
			spr.texture = sky_tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			spr.centered = true
			spr.position = Vector2(0.0, -395.0)
			spr.scale = Vector2(1.0, 1.55)
			hd_layer.add_child(spr)

			pb.add_child(hd_layer)
			# Place AFTER BOTH Parallax2D10 and Parallax2D9 (underground stone layers) so painted sky is visible above ground on Sparse/SkyMine/Funnel/all maps!
			var idx_under: int = 0
			for under_name in ["Parallax2D10", "Parallax2D9"]:
				var pu = pb.get_node_or_null(under_name)
				if is_instance_valid(pu):
					idx_under = maxi(idx_under, pu.get_index() + 1)
			pb.move_child(hd_layer, mini(idx_under, pb.get_child_count() - 1))
			hd_layer.z_index = 0
		hd_layer.visible = true
	elif is_instance_valid(hd_layer):
		hd_layer.visible = false

	# Upgrade surface Miner's Cottage, Stockpile, Caravan, Doghouse, Mushroom, Trees & HUD Stopwatch!
	_apply_surface_hd_props(mine, enable_hd)
	_apply_surface_hd_props.call_deferred(mine, enable_hd)

static func _apply_surface_hd_props(mine: Node, enable_hd: bool) -> void:
	var depot_tex: Texture2D = ASSETS.get_texture("hd_coal_depot.png") if enable_hd else null
	var cottage_tex: Texture2D = ASSETS.get_texture("hd_miners_cottage.png") if enable_hd else null
	var caravan_tex: Texture2D = ASSETS.get_texture("props/hd_camper_van.png") if enable_hd else null
	var dog_tex: Texture2D = ASSETS.get_texture("props/hd_house_dog.png") if enable_hd else null
	var mush_tex: Texture2D = ASSETS.get_texture("props/hd_house_mushroom.png") if enable_hd else null
	var tree_tex: Texture2D = ASSETS.get_texture("props/hd_alpine_tree.png") if enable_hd else null

	# Upgrade Stockpile sprite cleanly matching 80x48 world footprint
	var sp = mine.get_node_or_null("Stockpile")
	if is_instance_valid(sp):
		var sp_spr: Sprite2D = sp as Sprite2D if (sp is Sprite2D) else (sp.find_child("*Sprite*", true, false) as Sprite2D)
		if is_instance_valid(sp_spr):
			if not sp_spr.has_meta("hd_orig_tex"):
				sp_spr.set_meta("hd_orig_tex", sp_spr.texture)
				sp_spr.set_meta("hd_orig_scale", sp_spr.scale)
				sp_spr.set_meta("hd_orig_offset", sp_spr.offset)
			if enable_hd and depot_tex != null:
				sp_spr.texture = depot_tex
				sp_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				var sc: float = 96.0 / float(depot_tex.get_width())
				sp_spr.scale = Vector2(sc, sc)
				sp_spr.offset = Vector2(0.0, -float(depot_tex.get_height()) * 0.14)
			elif not enable_hd and sp_spr.has_meta("hd_orig_tex"):
				sp_spr.texture = sp_spr.get_meta("hd_orig_tex")
				sp_spr.scale = sp_spr.get_meta("hd_orig_scale")
				sp_spr.offset = sp_spr.get_meta("hd_orig_offset")
				sp_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Upgrade Miner's HomeWithDoor sprite matching 80x80 world footprint
	if cottage_tex != null or not enable_hd:
		for child in mine.find_children("*", "Sprite2D", true, false):
			var s := child as Sprite2D
			if not is_instance_valid(s) or not s.texture:
				continue
			var rpath: String = str(s.texture.resource_path)
			if ("HomeWithDoor" in rpath or s.has_meta("hd_is_cottage")) and not ("Mermaid" in s.name):
				if not s.has_meta("hd_is_cottage"):
					s.set_meta("hd_is_cottage", true)
					s.set_meta("hd_orig_tex", s.texture)
					s.set_meta("hd_orig_scale", s.scale)
					s.set_meta("hd_orig_offset", s.offset)
				if enable_hd and cottage_tex != null:
					s.texture = cottage_tex
					s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
					var sc2: float = 92.0 / float(cottage_tex.get_width())
					s.scale = Vector2(sc2, sc2)
					s.offset = Vector2(0.0, -float(cottage_tex.get_height()) * 0.08)
				elif not enable_hd:
					s.texture = s.get_meta("hd_orig_tex")
					s.scale = s.get_meta("hd_orig_scale")
					s.offset = s.get_meta("hd_orig_offset")
					s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			elif "EmployeeHouse.png" in rpath or "house_03.png" in rpath or s.has_meta("hd_is_caravan"):
				_swap_world_prop(s, "hd_is_caravan", caravan_tex, 88.0, -0.06, enable_hd)
			elif "house_dog.png" in rpath or s.has_meta("hd_is_dog"):
				_swap_world_prop(s, "hd_is_dog", dog_tex, 58.0, -0.08, enable_hd)
			elif "house_mushroom.png" in rpath or s.has_meta("hd_is_mush"):
				_swap_world_prop(s, "hd_is_mush", mush_tex, 78.0, -0.08, enable_hd)
			elif ("BigTree" in rpath or "simpleTree" in rpath or "simpleMediumTree" in rpath or s.has_meta("hd_is_tree")) and not ("Dead" in rpath or "Dying" in rpath):
				_swap_world_prop(s, "hd_is_tree", tree_tex, 64.0, -0.10, enable_hd)

	# Also upgrade HUD Stopwatch face if present
	var watch_tex: Texture2D = ASSETS.get_texture("props/hd_stopwatch_face.png") if enable_hd else null
	if watch_tex != null or not enable_hd:
		var gui_root: Node = Game.gui if (Game and "gui" in Game and is_instance_valid(Game.gui)) else mine
		for tr_node in gui_root.find_children("*", "TextureRect", true, false):
			var tr := tr_node as TextureRect
			if not is_instance_valid(tr) or not tr.texture:
				continue
			var tr_path: String = str(tr.texture.resource_path)
			if "stopwatch_face.png" in tr_path or tr.has_meta("hd_is_stopwatch"):
				if not tr.has_meta("hd_is_stopwatch"):
					tr.set_meta("hd_is_stopwatch", true)
					tr.set_meta("hd_orig_tex", tr.texture)
					tr.set_meta("hd_orig_expand", tr.expand_mode)
					tr.set_meta("hd_orig_stretch", tr.stretch_mode)
				if enable_hd and watch_tex != null:
					tr.texture = watch_tex
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				elif not enable_hd:
					tr.texture = tr.get_meta("hd_orig_tex")
					tr.expand_mode = int(tr.get_meta("hd_orig_expand"))
					tr.stretch_mode = int(tr.get_meta("hd_orig_stretch"))
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func _swap_world_prop(s: Sprite2D, tag: String, hd_tex: Texture2D, target_w: float, y_off_ratio: float, enable_hd: bool) -> void:
	if not s.has_meta(tag):
		s.set_meta(tag, true)
		s.set_meta("hd_orig_tex", s.texture)
		s.set_meta("hd_orig_scale", s.scale)
		s.set_meta("hd_orig_offset", s.offset)
	if enable_hd and hd_tex != null:
		s.texture = hd_tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sc: float = target_w / float(hd_tex.get_width())
		s.scale = Vector2(sc, sc)
		s.offset = Vector2(0.0, float(hd_tex.get_height()) * y_off_ratio)
	elif not enable_hd and s.has_meta("hd_orig_tex"):
		s.texture = s.get_meta("hd_orig_tex")
		s.scale = s.get_meta("hd_orig_scale")
		s.offset = s.get_meta("hd_orig_offset")
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func update_sky_time_of_day(mine: Node, shift_ratio: float, light_tex: Texture2D) -> void:
	if not is_instance_valid(mine):
		return
	var pb = mine.get_node_or_null("ParallaxBackground")
	if not is_instance_valid(pb):
		return
	var hd_layer = pb.get_node_or_null("RemasteredHDSkyParallax")
	if not is_instance_valid(hd_layer) or not hd_layer.visible:
		return
	# shift_ratio: 1.0 (morning start) -> 0.40 (golden hour) -> 0.0 (starlit dusk)
	var r: float = clampf(shift_ratio, 0.0, 1.0)
	var sky_mod: Color
	var zen_col: Color
	if r >= 0.42:
		var t1: float = (1.0 - r) / 0.58
		sky_mod = Color(1.03, 1.02, 1.00).lerp(Color(1.08, 0.92, 0.78), t1)
		zen_col = Color(0.24, 0.46, 0.74).lerp(Color(0.26, 0.34, 0.62), t1)
	else:
		var t2: float = (0.42 - r) / 0.42
		sky_mod = Color(1.08, 0.92, 0.78).lerp(Color(0.56, 0.60, 0.86), t2)
		zen_col = Color(0.26, 0.34, 0.62).lerp(Color(0.08, 0.11, 0.24), t2)

	var spr = hd_layer.get_node_or_null("HDSkySprite")
	if is_instance_valid(spr) and spr is Sprite2D:
		(spr as Sprite2D).modulate = sky_mod
	var zen = hd_layer.get_node_or_null("ZenithSkyCap")
	if is_instance_valid(zen) and zen is ColorRect:
		(zen as ColorRect).color = zen_col

	# Auto-kindle warm golden evening lanterns on surface Stockpile as dusk approaches!
	if light_tex != null:
		var sp = mine.get_node_or_null("Stockpile")
		if is_instance_valid(sp) and sp is Node2D:
			var lantern = sp.get_node_or_null("DuskLanternLight")
			if not is_instance_valid(lantern):
				lantern = PointLight2D.new()
				lantern.name = "DuskLanternLight"
				lantern.texture = light_tex
				lantern.texture_scale = 1.6
				lantern.color = Color(1.0, 0.82, 0.46)
				lantern.blend_mode = Light2D.BLEND_MODE_ADD
				sp.add_child(lantern)
			var dusk_amt: float = clampf((0.55 - r) / 0.45, 0.0, 1.0)
			(lantern as PointLight2D).energy = dusk_amt * 0.55
			(lantern as PointLight2D).enabled = dusk_amt > 0.04
