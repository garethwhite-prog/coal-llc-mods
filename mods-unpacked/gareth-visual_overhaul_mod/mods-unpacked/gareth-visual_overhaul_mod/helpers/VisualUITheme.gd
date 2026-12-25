class_name VisualUITheme
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualConfig.gd")
const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")

const STYLEBOX_PATHS: Array[String] = [
	"res://resources_UI/NormalStyleBox.tres",
	"res://resources_UI/SelectedStyleBox.tres",
	"res://resources_UI/FocusedStyleBox.tres",
	"res://resources_UI/DisabledStyleBox.tres",
	"res://resources_UI/normal_stretched.tres",
	"res://resources_UI/selected_stretched.tres",
	"res://resources_UI/disabled_stretched.tres"
]

const ICON_HD_SHADER_CODE := """
shader_type canvas_item;

uniform float hd_strength : hint_range(0.0, 1.0) = 0.85;
varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (c.a < 0.04) {
		float a_up = texture(TEXTURE, UV - vec2(0.0, px.y * 1.4)).a;
		float a_lt = texture(TEXTURE, UV - vec2(px.x * 1.4, 0.0)).a;
		float shadow = max(a_up, a_lt) * 0.35 * hd_strength;
		if (shadow > 0.02) {
			COLOR = vec4(0.0, 0.0, 0.0, shadow) * v_modulate;
		} else {
			discard;
		}
	} else {
		vec4 c_l = texture(TEXTURE, UV - vec2(px.x, 0.0));
		vec4 c_r = texture(TEXTURE, UV + vec2(px.x, 0.0));
		vec4 c_u = texture(TEXTURE, UV - vec2(0.0, px.y));
		vec4 c_d = texture(TEXTURE, UV + vec2(0.0, px.y));

		vec3 avg = (c_l.rgb * c_l.a + c_r.rgb * c_r.a + c_u.rgb * c_u.a + c_d.rgb * c_d.a + c.rgb * c.a * 4.0)
			/ max(0.001, c_l.a + c_r.a + c_u.a + c_d.a + c.a * 4.0);
		vec3 col = mix(c.rgb, avg, 0.24 * hd_strength);

		float l_l = dot(c_l.rgb, vec3(0.299, 0.587, 0.114)) * c_l.a;
		float l_r = dot(c_r.rgb, vec3(0.299, 0.587, 0.114)) * c_r.a;
		float l_u = dot(c_u.rgb, vec3(0.299, 0.587, 0.114)) * c_u.a;
		float l_d = dot(c_d.rgb, vec3(0.299, 0.587, 0.114)) * c_d.a;
		float bevel = clamp((l_r - l_l) * -0.45 + (l_d - l_u) * -0.45, -0.25, 0.35);

		float edge_alpha = min(min(c_l.a, c_r.a), min(c_u.a, c_d.a));
		float is_edge = smoothstep(0.65, 0.05, edge_alpha);
		float luma = dot(col, vec3(0.299, 0.587, 0.114));

		if (luma < 0.09) {
			col = mix(col, vec3(0.18, 0.22, 0.30), 0.72 * hd_strength);
			col += vec3(0.62, 0.72, 0.92) * is_edge * 0.45 * hd_strength;
		} else {
			col = col * (1.0 + bevel * 0.55 * hd_strength);
			col += vec3(1.0, 0.92, 0.72) * is_edge * 0.14 * hd_strength;
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.25)), c.a) * v_modulate;
	}
}
"""

static var _vanilla_saved: bool = false
static var _vanilla_sb_textures: Dictionary = {}
static var _vanilla_theme_backup: Dictionary = {}
static var _hd_frame_textures: Dictionary = {}
static var _hd_icon_mat: ShaderMaterial = null
static var _hd_panel_sb: StyleBoxFlat = null
static var _hd_card_sb: StyleBoxFlat = null

static func _make_9slice_frame(fill_top: Color, fill_bot: Color, border_outer: Color, border_inner: Color) -> ImageTexture:
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var t: float = float(y) / float(sz - 1)
		var fill: Color = fill_top.lerp(fill_bot, t)
		for x in range(sz):
			var dist_edge: int = mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y))
			var col: Color = fill
			# Clean rounded 3px corner cut
			var cx: int = mini(x, sz - 1 - x)
			var cy: int = mini(y, sz - 1 - y)
			if cx + cy <= 1:
				col = Color(0.0, 0.0, 0.0, 0.0)
			elif dist_edge <= 1 or (cx + cy == 2):
				col = border_outer
			elif dist_edge == 2 or dist_edge == 3:
				col = border_inner
			elif dist_edge == 4:
				col = fill.darkened(0.28)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func _ensure_hd_resources() -> void:
	if _hd_frame_textures.is_empty():
		_hd_frame_textures["normal"] = _make_9slice_frame(
			Color(0.11, 0.14, 0.21, 0.95),
			Color(0.07, 0.09, 0.14, 0.96),
			Color(0.03, 0.04, 0.06, 1.0),
			Color(0.76, 0.59, 0.27, 0.96)
		)
		_hd_frame_textures["selected"] = _make_9slice_frame(
			Color(0.18, 0.23, 0.34, 0.97),
			Color(0.11, 0.15, 0.23, 0.98),
			Color(0.05, 0.04, 0.02, 1.0),
			Color(1.00, 0.84, 0.40, 1.0)
		)
		_hd_frame_textures["focused"] = _make_9slice_frame(
			Color(0.15, 0.21, 0.31, 0.97),
			Color(0.10, 0.14, 0.21, 0.98),
			Color(0.04, 0.06, 0.09, 1.0),
			Color(0.45, 0.88, 1.00, 0.98)
		)
		_hd_frame_textures["disabled"] = _make_9slice_frame(
			Color(0.12, 0.14, 0.18, 0.90),
			Color(0.08, 0.09, 0.12, 0.92),
			Color(0.04, 0.04, 0.06, 0.95),
			Color(0.32, 0.36, 0.44, 0.85)
		)

	if _hd_panel_sb == null:
		_hd_panel_sb = StyleBoxFlat.new()
		_hd_panel_sb.bg_color = Color(0.08, 0.10, 0.15, 0.94)
		_hd_panel_sb.border_color = Color(0.76, 0.59, 0.27, 0.92)
		_hd_panel_sb.set_border_width_all(2)
		_hd_panel_sb.set_corner_radius_all(8)
		_hd_panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		_hd_panel_sb.shadow_size = 8
		_hd_panel_sb.content_margin_left = 10.0
		_hd_panel_sb.content_margin_right = 10.0
		_hd_panel_sb.content_margin_top = 8.0
		_hd_panel_sb.content_margin_bottom = 8.0

	if _hd_card_sb == null:
		_hd_card_sb = StyleBoxFlat.new()
		_hd_card_sb.bg_color = Color(0.12, 0.15, 0.22, 0.95)
		_hd_card_sb.border_color = Color(0.68, 0.53, 0.26, 0.85)
		_hd_card_sb.set_border_width_all(2)
		_hd_card_sb.set_corner_radius_all(6)
		_hd_card_sb.content_margin_left = 8.0
		_hd_card_sb.content_margin_right = 8.0
		_hd_card_sb.content_margin_top = 6.0
		_hd_card_sb.content_margin_bottom = 6.0

	if _hd_icon_mat == null:
		var sh := Shader.new()
		sh.code = ICON_HD_SHADER_CODE
		_hd_icon_mat = ShaderMaterial.new()
		_hd_icon_mat.shader = sh

static func get_hd_icon_material() -> ShaderMaterial:
	_ensure_hd_resources()
	return _hd_icon_mat

static func apply_global_theme(enabled: bool) -> void:
	_ensure_hd_resources()

	# 1. Swap textures on all 7 shared vanilla StyleBoxTexture resources (affects EVERY panel/button/tab/HUD box!)
	for path in STYLEBOX_PATHS:
		if not ResourceLoader.exists(path):
			continue
		var sb = load(path)
		if not (sb is StyleBoxTexture):
			continue
		var sbt := sb as StyleBoxTexture
		if not _vanilla_sb_textures.has(path):
			_vanilla_sb_textures[path] = {
				"tex": sbt.texture,
				"ml": sbt.texture_margin_left,
				"mt": sbt.texture_margin_top,
				"mr": sbt.texture_margin_right,
				"mb": sbt.texture_margin_bottom
			}
		if enabled:
			var lower: String = path.to_lower()
			if "selected" in lower:
				sbt.texture = _hd_frame_textures["selected"]
			elif "focused" in lower:
				sbt.texture = _hd_frame_textures["focused"]
			elif "disabled" in lower:
				sbt.texture = _hd_frame_textures["disabled"]
			else:
				sbt.texture = _hd_frame_textures["normal"]
			sbt.texture_margin_left = 8.0
			sbt.texture_margin_top = 8.0
			sbt.texture_margin_right = 8.0
			sbt.texture_margin_bottom = 8.0
		else:
			var orig: Dictionary = _vanilla_sb_textures[path]
			sbt.texture = orig["tex"]
			sbt.texture_margin_left = float(orig["ml"])
			sbt.texture_margin_top = float(orig["mt"])
			sbt.texture_margin_right = float(orig["mr"])
			sbt.texture_margin_bottom = float(orig["mb"])

	# 2. Restyle shared StyleBoxFlat badges
	for flat_path in ["res://resources_UI/unlockable_item_box.tres", "res://resources_UI/rank_value_box.tres"]:
		if ResourceLoader.exists(flat_path):
			var fb = load(flat_path)
			if fb is StyleBoxFlat:
				var sbf := fb as StyleBoxFlat
				if not _vanilla_sb_textures.has(flat_path):
					_vanilla_sb_textures[flat_path] = {"bg": sbf.bg_color, "bc": sbf.border_color}
				if enabled:
					if "unlockable" in flat_path:
						sbf.bg_color = Color(0.12, 0.36, 0.24, 0.96)
						sbf.border_color = Color(0.95, 0.78, 0.32, 1.0)
					else:
						sbf.bg_color = Color(0.14, 0.20, 0.30, 0.96)
						sbf.border_color = Color(0.82, 0.65, 0.30, 1.0)
					sbf.anti_aliasing = true
				else:
					var orig_f: Dictionary = _vanilla_sb_textures[flat_path]
					sbf.bg_color = orig_f["bg"]
					sbf.border_color = orig_f["bc"]

	# 3. Upgrade global MainTheme.tres font colors & container styles
	if not ResourceLoader.exists("res://resources_UI/MainTheme.tres"):
		return
	var theme: Theme = load("res://resources_UI/MainTheme.tres")
	if not theme:
		return

	var ivory := Color(0.95, 0.92, 0.85, 1.0)
	var gold := Color(1.0, 0.86, 0.46, 1.0)
	var muted := Color(0.62, 0.65, 0.72, 0.85)
	var black := Color(0.0, 0.0, 0.0, 1.0)

	if enabled:
		theme.set_color("font_color", "Label", ivory)
		theme.set_color("default_color", "RichTextLabel", ivory)
		theme.set_color("font_color", "Button", ivory)
		theme.set_color("font_focus_color", "Button", gold)
		theme.set_color("font_hover_color", "Button", gold)
		theme.set_color("font_hover_pressed_color", "Button", gold)
		theme.set_color("font_pressed_color", "Button", gold)
		theme.set_color("font_disabled_color", "Button", muted)
		theme.set_color("font_color", "CheckBox", ivory)
		theme.set_color("font_hover_color", "CheckBox", gold)
		theme.set_color("font_pressed_color", "CheckBox", gold)
		theme.set_color("font_color", "CheckButton", ivory)
		theme.set_color("font_hover_color", "CheckButton", gold)
		theme.set_color("font_color", "OptionButton", ivory)
		theme.set_color("font_hover_color", "OptionButton", gold)
		theme.set_color("font_color", "LineEdit", ivory)
		theme.set_color("font_placeholder_color", "LineEdit", Color(0.65, 0.68, 0.76, 0.85))
		theme.set_color("font_selected_color", "TabContainer", gold)
		theme.set_color("font_hovered_color", "TabContainer", gold)
		theme.set_color("font_unselected_color", "TabContainer", Color(0.76, 0.78, 0.84, 0.92))
		theme.set_color("font_disabled_color", "TabContainer", muted)
		theme.set_color("font_selected_color", "TabBar", gold)
		theme.set_color("font_hovered_color", "TabBar", gold)
		theme.set_color("font_unselected_color", "TabBar", Color(0.76, 0.78, 0.84, 0.92))
		theme.set_color("font_color", "TooltipLabel", ivory)
		theme.set_color("font_color", "PopupMenu", ivory)
		theme.set_color("font_hover_color", "PopupMenu", gold)

		theme.set_stylebox("panel", "PanelContainer", _hd_panel_sb)
		theme.set_stylebox("panel", "Panel", _hd_panel_sb)
		theme.set_stylebox("panel", "TabContainer", _hd_panel_sb)
		theme.set_stylebox("panel", "PopupPanel", _hd_panel_sb)
		theme.set_stylebox("panel", "PopupMenu", _hd_panel_sb)
		theme.set_stylebox("normal", "LineEdit", _hd_card_sb)
		theme.set_stylebox("focus", "LineEdit", _hd_card_sb)
	else:
		theme.set_color("font_color", "Label", black)
		theme.set_color("default_color", "RichTextLabel", black)
		theme.set_color("font_color", "Button", black)
		theme.set_color("font_focus_color", "Button", black)
		theme.set_color("font_hover_color", "Button", black)
		theme.set_color("font_hover_pressed_color", "Button", black)
		theme.set_color("font_pressed_color", "Button", black)
		theme.set_color("font_disabled_color", "Button", Color(0, 0, 0, 0.33))
		theme.set_color("font_selected_color", "TabContainer", black)
		theme.set_color("font_hovered_color", "TabContainer", black)
		theme.set_color("font_unselected_color", "TabContainer", Color(0.22, 0.22, 0.22, 1.0))
		theme.set_color("font_color", "TooltipLabel", black)
		theme.clear_stylebox("panel", "PanelContainer")
		theme.clear_stylebox("panel", "Panel")
		theme.clear_stylebox("panel", "TabContainer")
		theme.clear_stylebox("panel", "PopupPanel")
		theme.clear_stylebox("panel", "PopupMenu")
		theme.clear_stylebox("normal", "LineEdit")
		theme.clear_stylebox("focus", "LineEdit")

static func enhance_ui_subtree(root: Node, enabled: bool) -> void:
	if not is_instance_valid(root):
		return
	_ensure_hd_resources()
	var icon_mat: ShaderMaterial = get_hd_icon_material()
	var backpack_tex: Texture2D = ASSETS.get_texture("hd_backpack.png") if enabled else null

	var stack: Array = [root]
	var visited: int = 0
	while not stack.is_empty() and visited < 1800:
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		visited += 1

		# Avoid recoloring custom Monopoly Weapon Workers cards (they have intentional colour sets!)
		if n.name == "Weapon Workers":
			continue

		if n is Control:
			var ctrl := n as Control
			# Fix hardcoded black/dark text overrides that would be unreadable on Forged-Obsidian panels
			if enabled and (ctrl is Label or ctrl is RichTextLabel or ctrl is Button):
				var prop: String = "default_color" if (ctrl is RichTextLabel) else "font_color"
				if ctrl.has_theme_color_override(prop):
					var c: Color = ctrl.get_theme_color(prop)
					var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
					if lum < 0.22:
						ctrl.add_theme_color_override(prop, Color(0.95, 0.92, 0.85, c.a))

			# Convert any hardcoded cream/yellowish ColorRect or Panel StyleBoxFlat to Forged-Obsidian
			if ctrl is ColorRect and ctrl.name != "PostProcessRect" and ctrl.name != "RemasteredBGVignette":
				var cr := ctrl as ColorRect
				if enabled and cr.color.r > 0.78 and cr.color.g > 0.70 and cr.color.b > 0.50 and cr.color.a > 0.5:
					if not cr.has_meta("hd_orig_color"):
						cr.set_meta("hd_orig_color", cr.color)
					cr.color = Color(0.08, 0.10, 0.15, 0.94)
				elif (not enabled) and cr.has_meta("hd_orig_color"):
					cr.color = cr.get_meta("hd_orig_color")

			# Replace crude MS-Paint Backpack icon with Nano Banana HD Backpack + apply GPU HD Icon Shader to all item/bonus/employee icons!
			if ctrl is TextureRect:
				var tr := ctrl as TextureRect
				if tr.texture and tr.name != "RemasteredHDBackground":
					var rpath: String = str(tr.texture.resource_path)
					if "Backpack.png" in rpath:
						if not tr.has_meta("hd_orig_tex"):
							tr.set_meta("hd_orig_tex", tr.texture)
						if enabled and backpack_tex != null:
							tr.texture = backpack_tex
							tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
							tr.material = null
						elif not enabled and tr.has_meta("hd_orig_tex"):
							tr.texture = tr.get_meta("hd_orig_tex")
							tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					elif tr.texture.get_width() <= 160 and tr.texture.get_height() <= 160:
						if enabled:
							if tr.material == null:
								tr.material = icon_mat
						elif tr.material == icon_mat:
							tr.material = null

			# Also upgrade TextureButton icons (like the Backpack Inventory button in HUD!)
			if ctrl is TextureButton:
				var tb := ctrl as TextureButton
				if tb.texture_normal:
					var rpath2: String = str(tb.texture_normal.resource_path)
					if "Backpack.png" in rpath2:
						if not tb.has_meta("hd_orig_tex"):
							tb.set_meta("hd_orig_tex", tb.texture_normal)
						if enabled and backpack_tex != null:
							tb.texture_normal = backpack_tex
							tb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
							tb.ignore_texture_size = true
							tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
						elif not enabled and tb.has_meta("hd_orig_tex"):
							tb.texture_normal = tb.get_meta("hd_orig_tex")
							tb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					elif tb.texture_normal.get_width() <= 128 and tb.texture_normal.get_height() <= 128:
						if enabled:
							if tb.material == null:
								tb.material = icon_mat
						elif tb.material == icon_mat:
							tb.material = null

		for ch in n.get_children():
			stack.append(ch)
