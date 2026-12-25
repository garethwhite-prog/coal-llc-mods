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

uniform float hd_strength : hint_range(0.0, 1.0) = 0.90;
varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

bool col_eq(vec4 a, vec4 b) {
	return (abs(a.a - b.a) < 0.25) && (length(a.rgb - b.rgb) < 0.16);
}

vec4 sample_cell(sampler2D tex, vec2 tc, vec2 tsize) {
	if (tc.x < 0.0 || tc.y < 0.0 || tc.x >= tsize.x || tc.y >= tsize.y) {
		return vec4(0.0);
	}
	return texture(tex, (tc + vec2(0.5)) / tsize);
}

void fragment() {
	vec2 tsize = vec2(textureSize(TEXTURE, 0));
	// High-res painted icons (> 64px) render directly with crisp linear filtering
	if (tsize.x > 64.0 || tsize.y > 64.0) {
		COLOR = texture(TEXTURE, UV) * v_modulate;
	} else {
		vec2 p = UV * tsize;
		vec2 tc = floor(p);
		vec2 f = fract(p);

		vec4 c = sample_cell(TEXTURE, tc, tsize);
		vec4 u = sample_cell(TEXTURE, tc + vec2(0.0, -1.0), tsize);
		vec4 d = sample_cell(TEXTURE, tc + vec2(0.0,  1.0), tsize);
		vec4 l = sample_cell(TEXTURE, tc + vec2(-1.0, 0.0), tsize);
		vec4 r = sample_cell(TEXTURE, tc + vec2( 1.0, 0.0), tsize);

		// Sub-pixel xBR / Scale2x diagonal corner smoothing removes chunky square stair-stepping
		vec4 out_c = c;
		bool u_eq_d = col_eq(u, d);
		bool l_eq_r = col_eq(l, r);
		if (!u_eq_d && !l_eq_r) {
			if (col_eq(u, l) && !col_eq(c, u)) {
				float diag = smoothstep(0.62, 0.34, f.x + f.y);
				out_c = mix(out_c, (u + l) * 0.5, diag * hd_strength);
			}
			if (col_eq(u, r) && !col_eq(c, u)) {
				float diag = smoothstep(0.62, 0.34, (1.0 - f.x) + f.y);
				out_c = mix(out_c, (u + r) * 0.5, diag * hd_strength);
			}
			if (col_eq(d, l) && !col_eq(c, d)) {
				float diag = smoothstep(0.62, 0.34, f.x + (1.0 - f.y));
				out_c = mix(out_c, (d + l) * 0.5, diag * hd_strength);
			}
			if (col_eq(d, r) && !col_eq(c, d)) {
				float diag = smoothstep(0.62, 0.34, (1.0 - f.x) + (1.0 - f.y));
				out_c = mix(out_c, (d + r) * 0.5, diag * hd_strength);
			}
		}

		if (out_c.a < 0.08) {
			// Soft ambient drop shadow behind icon silhouette
			vec4 s_u = sample_cell(TEXTURE, tc + vec2(0.0, -1.0), tsize);
			vec4 s_l = sample_cell(TEXTURE, tc + vec2(-1.0, 0.0), tsize);
			float sh = max(s_u.a, s_l.a) * 0.34 * hd_strength;
			if (sh > 0.02) {
				COLOR = vec4(0.0, 0.0, 0.0, sh) * v_modulate;
			} else {
				discard;
			}
		} else {
			// Smooth 3D painted bevel lighting + metallic/crystal rim gleam
			float l_l = dot(l.rgb, vec3(0.299, 0.587, 0.114)) * l.a;
			float l_r = dot(r.rgb, vec3(0.299, 0.587, 0.114)) * r.a;
			float l_u = dot(u.rgb, vec3(0.299, 0.587, 0.114)) * u.a;
			float l_d = dot(d.rgb, vec3(0.299, 0.587, 0.114)) * d.a;
			float bevel = clamp((l_r - l_l) * -0.45 + (l_d - l_u) * -0.45, -0.22, 0.34);

			float edge_alpha = min(min(l.a, r.a), min(u.a, d.a));
			float is_edge = smoothstep(0.65, 0.05, edge_alpha);
			float luma = dot(out_c.rgb, vec3(0.299, 0.587, 0.114));

			vec3 col = out_c.rgb;
			if (luma < 0.09) {
				// Upgrade pure-black silhouettes (Org Chart icons, iron frames) to burnished steel with silver rim
				col = mix(col, vec3(0.20, 0.25, 0.34), 0.78 * hd_strength);
				col += vec3(0.66, 0.76, 0.94) * is_edge * 0.48 * hd_strength;
			} else {
				col = col * (1.0 + bevel * 0.52 * hd_strength);
				// Subtle top-left painted specular curve inside each texel
				float gloss = smoothstep(0.95, 0.10, length(f - vec2(0.28, 0.24))) * 0.10 * hd_strength;
				col += vec3(1.0, 0.95, 0.84) * (is_edge * 0.14 + gloss);
			}

			COLOR = vec4(clamp(col, vec3(0.0), vec3(1.28)), out_c.a) * v_modulate;
		}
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
static var _rarity_sbs: Array = []

static func _ensure_rarity_boxes() -> void:
	if not _rarity_sbs.is_empty():
		return
	var configs: Array = [
		[Color(0.11, 0.13, 0.19, 0.96), Color(0.64, 0.50, 0.30, 0.88), Color(0.0, 0.0, 0.0, 0.0), 0],          # 0: Common / Bronze
		[Color(0.09, 0.15, 0.24, 0.96), Color(0.26, 0.72, 0.96, 0.92), Color(0.20, 0.65, 0.98, 0.18), 4],      # 1: Rare / Sapphire-Emerald
		[Color(0.14, 0.11, 0.24, 0.96), Color(0.74, 0.42, 0.98, 0.94), Color(0.68, 0.34, 0.96, 0.22), 5],      # 2: Epic / Amethyst-Gold
		[Color(0.20, 0.10, 0.16, 0.97), Color(0.98, 0.34, 0.52, 0.96), Color(0.98, 0.28, 0.46, 0.26), 6],      # 3: Legendary / Ruby-Diamond
		[Color(0.10, 0.19, 0.14, 0.97), Color(0.38, 0.96, 0.48, 0.96), Color(0.32, 0.95, 0.44, 0.28), 7],      # 4: Mythic / Spinel-Uranium-Moonstone
		[Color(0.18, 0.15, 0.09, 0.98), Color(1.00, 0.84, 0.36, 1.00), Color(1.00, 0.78, 0.24, 0.34), 9]       # 5: Celestial / Onyx / Beyond-Onyx / Industrial
	]
	for cfg in configs:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cfg[0]
		sb.border_color = cfg[1]
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(7)
		if int(cfg[3]) > 0:
			sb.shadow_color = cfg[2]
			sb.shadow_size = int(cfg[3])
		sb.content_margin_left = 6.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 6.0
		sb.content_margin_bottom = 6.0
		_rarity_sbs.append(sb)

static func _classify_item_rarity(item: Resource) -> int:
	if item == null:
		return 0
	var nm: String = str(item.get("itemName") if "itemName" in item else "").to_lower()
	var itype: String = str(item.get("itemType") if "itemType" in item else "").to_lower()
	var price: float = float(item.get("itemBuyPrice") if "itemBuyPrice" in item else 0.0)
	if itype == "industrial_rig" or "onyx" in nm or "omnium" in nm or "void" in nm or "celestial" in nm or "quantum" in nm or price >= 1.0e18:
		return 5
	if "uranium" in nm or "moonstone" in nm or "spinel" in nm or "nuke" in nm or "hydrogen" in nm or "neutron" in nm or "furnace" in nm or price >= 5.0e7:
		return 4
	if "ruby" in nm or "diamond" in nm or "thumper" in nm or price >= 2.0e5:
		return 3
	if "amethyst" in nm or "gold" in nm or "conveyor" in nm or price >= 1.5e4:
		return 2
	if "sapphire" in nm or "emerald" in nm or "silver" in nm or price >= 1200.0:
		return 1
	return 0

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
	_ensure_rarity_boxes()
	var icon_mat: ShaderMaterial = get_hd_icon_material()
	var backpack_tex: Texture2D = ASSETS.get_texture("hd_backpack.png") if enabled else null
	var watch_tex: Texture2D = ASSETS.get_texture("props/hd_stopwatch_face.png") if enabled else null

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
			# Apply RPG Mineral Tier-Rarity glowing card frames to ShopItemCard panels!
			if ctrl is PanelContainer and ("item" in ctrl) and ctrl.get("item") != null:
				var pc := ctrl as PanelContainer
				if enabled:
					var tier_idx: int = _classify_item_rarity(ctrl.get("item"))
					pc.add_theme_stylebox_override("panel", _rarity_sbs[tier_idx])
				else:
					pc.remove_theme_stylebox_override("panel")
			# Brighten pure-black unpurchased Org Chart silhouettes (EmployeeNode) to crisp frosted steel so they're clearly visible on Forged-Obsidian!
			if enabled and ctrl.name == "EmployeeNode":
				if ctrl.modulate.r < 0.06 and ctrl.modulate.g < 0.06 and ctrl.modulate.b < 0.06 and ctrl.modulate.a > 0.5:
					ctrl.modulate = Color(0.58, 0.68, 0.84, 0.92)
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
					elif "stopwatch_face.png" in rpath:
						if not tr.has_meta("hd_orig_tex"):
							tr.set_meta("hd_orig_tex", tr.texture)
						if enabled and watch_tex != null:
							tr.texture = watch_tex
							tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
							tr.material = null
						elif not enabled and tr.has_meta("hd_orig_tex"):
							tr.texture = tr.get_meta("hd_orig_tex")
							tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					elif ("source_texture" in tr.texture) or tr.texture.get_width() > 64 or tr.texture.get_height() > 64:
						if enabled:
							tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
							if tr.material == icon_mat:
								tr.material = null
						elif tr.material == icon_mat:
							tr.material = null
					elif tr.texture.get_width() <= 64 and tr.texture.get_height() <= 64:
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
					elif ("source_texture" in tb.texture_normal) or tb.texture_normal.get_width() > 64 or tb.texture_normal.get_height() > 64:
						if enabled:
							tb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
							if tb.material == icon_mat:
								tb.material = null
						elif tb.material == icon_mat:
							tb.material = null
					elif tb.texture_normal.get_width() <= 64 and tb.texture_normal.get_height() <= 64:
						if enabled:
							if tb.material == null:
								tb.material = icon_mat
						elif tb.material == icon_mat:
							tb.material = null

		for ch in n.get_children():
			stack.append(ch)
