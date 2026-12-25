extends Node

const CFG := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualConfig.gd")
const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")
const MENU_FX := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualMenuOverhaul.gd")
const UI_THEME := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualUITheme.gd")
const ICON_REMASTER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualIconRemaster.gd")
const TILE_REMASTER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualTileRemaster.gd")

const POST_SHADER_CODE := """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float atmosphere_strength : hint_range(0.0, 1.0) = 0.65;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float headlamp_strength : hint_range(0.0, 2.0) = 1.00;
uniform float sharp_strength : hint_range(0.0, 1.0) = 0.28;
uniform float depth_norm : hint_range(0.0, 1.0) = 0.0;
uniform float aspect_ratio = 1.7777;
uniform vec2 player_uv = vec2(0.5, 0.5);
uniform vec2 aim_dir = vec2(1.0, 0.0);

uniform vec4 shock0 = vec4(0.5, 0.5, 1.5, 0.0);
uniform vec4 shock1 = vec4(0.5, 0.5, 1.5, 0.0);
uniform vec4 shock2 = vec4(0.5, 0.5, 1.5, 0.0);
uniform vec4 shock3 = vec4(0.5, 0.5, 1.5, 0.0);

vec2 compute_shock(vec2 uv, vec4 s, out float flash_out) {
	flash_out = 0.0;
	if (s.w <= 0.001 || s.z >= 1.0 || s.z <= 0.0) {
		return vec2(0.0);
	}
	vec2 diff = uv - s.xy;
	vec2 corr = vec2(diff.x * aspect_ratio, diff.y);
	float dist = length(corr);
	float radius = s.z * (0.48 + 0.12 * s.w);
	float width = 0.045 + 0.03 * s.z;
	float ring = exp(-pow((dist - radius) / width, 2.0));
	float fade = (1.0 - s.z) * (1.0 - s.z);
	vec2 dir = dist > 0.0001 ? (diff / dist) : vec2(0.0);
	flash_out = exp(-dist * 5.2) * fade * s.w * 0.42 + ring * fade * s.w * 0.22;
	return dir * ring * fade * 0.015 * s.w;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	float f0 = 0.0;
	float f1 = 0.0;
	float f2 = 0.0;
	float f3 = 0.0;
	vec2 disp = vec2(0.0);
	disp += compute_shock(uv, shock0, f0);
	disp += compute_shock(uv, shock1, f1);
	disp += compute_shock(uv, shock2, f2);
	disp += compute_shock(uv, shock3, f3);
	float blast_flash = clamp(f0 + f1 + f2 + f3, 0.0, 1.05);

	vec2 sample_uv = clamp(uv - disp, vec2(0.001), vec2(0.999));

	vec3 col;
	float disp_len = length(disp);
	if (disp_len > 0.0004) {
		vec2 ca = disp * 0.35;
		col.r = textureLod(screen_tex, clamp(sample_uv + ca, vec2(0.001), vec2(0.999)), 0.0).r;
		col.g = textureLod(screen_tex, sample_uv, 0.0).g;
		col.b = textureLod(screen_tex, clamp(sample_uv - ca, vec2(0.001), vec2(0.999)), 0.0).b;
	} else {
		col = textureLod(screen_tex, sample_uv, 0.0).rgb;
	}

	// HD-2D crisp micro-sharpening
	if (sharp_strength > 0.01) {
		vec2 px = SCREEN_PIXEL_SIZE;
		vec3 blur = (
			textureLod(screen_tex, clamp(sample_uv + vec2(px.x, 0.0), vec2(0.001), vec2(0.999)), 0.0).rgb +
			textureLod(screen_tex, clamp(sample_uv - vec2(px.x, 0.0), vec2(0.001), vec2(0.999)), 0.0).rgb +
			textureLod(screen_tex, clamp(sample_uv + vec2(0.0, px.y), vec2(0.001), vec2(0.999)), 0.0).rgb +
			textureLod(screen_tex, clamp(sample_uv - vec2(0.0, px.y), vec2(0.001), vec2(0.999)), 0.0).rgb
		) * 0.25;
		vec3 detail = clamp(col - blur, vec3(-0.16), vec3(0.16));
		col = max(col + detail * sharp_strength, vec3(0.0));
	}

	// Depth-reactive subterranean atmosphere grading
	vec3 c_surface = vec3(1.01, 1.00, 0.97);
	vec3 c_shallow = vec3(0.90, 0.97, 1.02);
	vec3 c_crystal = vec3(0.84, 0.91, 1.07);
	vec3 c_magma   = vec3(1.08, 0.88, 0.79);
	vec3 c_abyss   = vec3(0.94, 0.85, 1.11);

	vec3 depth_tint = mix(c_surface, c_shallow, smoothstep(0.0, 0.22, depth_norm));
	depth_tint = mix(depth_tint, c_crystal, smoothstep(0.22, 0.50, depth_norm));
	depth_tint = mix(depth_tint, c_magma, smoothstep(0.50, 0.78, depth_norm));
	depth_tint = mix(depth_tint, c_abyss, smoothstep(0.78, 1.0, depth_norm));

	// Preserve bright / saturated ores, gems, lasers, explosions in deep shadows
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c > 0.001) ? ((max_c - min_c) / max_c) : 0.0;
	float emissive_keep = smoothstep(0.32, 0.82, max_c * 0.68 + sat * 0.45);

	// Subterranean headlamp radial halo + directional flashlight cone
	vec2 rel = uv - player_uv;
	vec2 rel_corr = vec2(rel.x * aspect_ratio, rel.y);
	float p_dist = length(rel_corr);
	float halo = exp(-p_dist * p_dist * 4.4);

	vec2 aim_n = normalize(vec2(aim_dir.x * aspect_ratio, aim_dir.y) + vec2(0.0001, 0.0));
	vec2 rel_n = (p_dist > 0.0001) ? (rel_corr / p_dist) : aim_n;
	float cone_align = smoothstep(0.52, 0.96, dot(rel_n, aim_n));
	float cone_falloff = exp(-p_dist * 2.2) * smoothstep(0.02, 0.12, p_dist);
	float beam = cone_align * cone_falloff;

	float underground = smoothstep(0.04, 0.26, depth_norm);
	float darkness_amt = atmosphere_strength * underground * 0.30;
	float light_pool = clamp((halo * 0.88 + beam * 0.68) * clamp(headlamp_strength, 0.0, 1.5), 0.0, 1.25);

	float shimmer = hash21(floor(uv * 180.0 + vec2(TIME * 6.0, -TIME * 4.0))) * 0.035;
	vec3 warm_lamp = vec3(1.05, 0.95, 0.80) * (0.065 * light_pool * underground + beam * shimmer * underground) * headlamp_strength;

	vec3 graded = col * mix(vec3(1.0), depth_tint, atmosphere_strength * 0.72);
	float shadow_mul = 1.0 - darkness_amt * (1.0 - clamp(light_pool, 0.0, 1.0)) * (1.0 - emissive_keep * 0.72);
	graded = graded * shadow_mul + warm_lamp;

	vec2 v_rel = (uv - vec2(0.5)) * vec2(aspect_ratio * 0.78, 1.0);
	float v_dist = length(v_rel);
	float vig = smoothstep(0.54, 1.20, v_dist) * vignette_strength * (0.40 + 0.60 * underground);
	graded *= (1.0 - vig * 0.60 * (1.0 - emissive_keep * 0.55));

	graded += vec3(1.0, 0.72, 0.38) * blast_flash * 0.48;

	// Subtle emissive lift ONLY on saturated sparkling gems so HDR bloom catches crystals cleanly
	float gem_pop = smoothstep(0.58, 0.96, max_c) * smoothstep(0.32, 0.78, sat) * atmosphere_strength * 0.15;
	graded += col * gem_pop;

	COLOR = vec4(max(graded, vec3(0.0)), 1.0);
}
"""

var _post_layer: CanvasLayer = null
var _post_rect: ColorRect = null
var _post_mat: ShaderMaterial = null

var _headlamp_light: PointLight2D = null
var _flash_light: PointLight2D = null
var _flash_energy: float = 0.0
var _particles: GPUParticles2D = null
var _particle_mat: ParticleProcessMaterial = null
var _light_tex: GradientTexture2D = null
var _mote_tex: GradientTexture2D = null

var _tracked_scene: Node = null
var _tracked_mine: Node = null
var _tracked_player: Node2D = null
var _tracked_chunks_parent: Node = null
var _ui_scan_timer: float = 0.0
var _smooth_depth: float = 0.0
var _smooth_aim: Vector2 = Vector2.RIGHT

var _shocks: Array = []
var _vanilla_env_saved: bool = false
var _vanilla_env_state: Dictionary = {}
var _highest_biome_idx: int = 0
var _biome_banner: PanelContainer = null
var _biome_title_lbl: Label = null
var _biome_sub_lbl: Label = null
var _biome_banner_timer: float = 0.0
var _cam_shake_amp: float = 0.0
var _cam_shake_phase: float = 0.0

const BIOME_TIERS: Array = [
	{"min_m": 0,   "title": "SUNLIT SANDSTONE STRATA",      "sub": "Shallow Copper & Anthracite Seams",         "col": Color(0.96, 0.78, 0.44)},
	{"min_m": 30,  "title": "SAPPHIRE CRYSTAL CAVERNS",     "sub": "High-Pressure Azure & Iron Veins",          "col": Color(0.38, 0.78, 1.00)},
	{"min_m": 70,  "title": "BIOLUMINESCENT EMERALD GROTTO","sub": "Ancient Verdant & Amethyst Geode Pockets",   "col": Color(0.36, 0.96, 0.62)},
	{"min_m": 125, "title": "MOLTEN RUBY & MAGMA CORE",     "sub": "Superheated Gold, Ruby & Diamond Seams",     "col": Color(1.00, 0.42, 0.48)},
	{"min_m": 190, "title": "ONYX SINGULARITY ABYSS",       "sub": "Extreme Deep-Core Uranium, Moonstone & Onyx","col": Color(0.84, 0.56, 1.00)}
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	CFG.ensure_loaded()
	CFG.active_controller = self

	for _i in range(4):
		_shocks.append({"uv": Vector2(0.5, 0.5), "t": 1.5, "amp": 0.0})

	_build_textures()
	_build_post_process_layer()
	_connect_bus_signals()
	apply_settings()
	set_process(true)

func _build_textures() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.62, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.86, 1.0),
		Color(1.0, 0.89, 0.70, 0.65),
		Color(0.95, 0.76, 0.52, 0.18),
		Color(0.0, 0.0, 0.0, 0.0)
	])
	_light_tex = GradientTexture2D.new()
	_light_tex.width = 256
	_light_tex.height = 256
	_light_tex.fill = GradientTexture2D.FILL_RADIAL
	_light_tex.fill_from = Vector2(0.5, 0.5)
	_light_tex.fill_to = Vector2(0.5, 0.0)
	_light_tex.gradient = grad

	var mgrad := Gradient.new()
	mgrad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	mgrad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	_mote_tex = GradientTexture2D.new()
	_mote_tex.width = 32
	_mote_tex.height = 32
	_mote_tex.fill = GradientTexture2D.FILL_RADIAL
	_mote_tex.fill_from = Vector2(0.5, 0.5)
	_mote_tex.fill_to = Vector2(0.5, 0.0)
	_mote_tex.gradient = mgrad

func _build_post_process_layer() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.name = "VisualOverhaulPostLayer"
	_post_layer.layer = 0
	_post_layer.visible = false
	add_child(_post_layer)

	var sh := Shader.new()
	sh.code = POST_SHADER_CODE

	_post_mat = ShaderMaterial.new()
	_post_mat.shader = sh

	_post_rect = ColorRect.new()
	_post_rect.name = "PostProcessRect"
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_rect.z_index = 4000
	_post_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_post_rect.material = _post_mat
	_post_layer.add_child(_post_rect)

	# Sleek Subterranean Depth Biome Discovery Banner (top-center HUD)
	var center := CenterContainer.new()
	center.name = "BiomeDiscoveryAnchor"
	center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 98.0
	center.offset_bottom = 166.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_layer.add_child(center)

	_biome_banner = PanelContainer.new()
	_biome_banner.visible = false
	_biome_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.08, 0.13, 0.92)
	bsb.border_color = Color(0.95, 0.78, 0.34, 0.95)
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(10)
	bsb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	bsb.shadow_size = 10
	bsb.content_margin_left = 24.0
	bsb.content_margin_right = 24.0
	bsb.content_margin_top = 8.0
	bsb.content_margin_bottom = 8.0
	_biome_banner.add_theme_stylebox_override("panel", bsb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_biome_title_lbl = Label.new()
	_biome_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_biome_title_lbl.add_theme_font_size_override("font_size", 17)
	_biome_sub_lbl = Label.new()
	_biome_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_biome_sub_lbl.add_theme_font_size_override("font_size", 12)
	_biome_sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92, 0.92))
	vb.add_child(_biome_title_lbl)
	vb.add_child(_biome_sub_lbl)
	_biome_banner.add_child(vb)
	center.add_child(_biome_banner)

func _connect_bus_signals() -> void:
	if Bus and Bus.has_signal("BombExplode"):
		if not Bus.is_connected("BombExplode", _on_bomb_explode):
			Bus.connect("BombExplode", _on_bomb_explode)

func _on_bomb_explode(pos, radius, _damage = 0.0) -> void:
	if CFG.preset == CFG.PRESET_VANILLA_OFF or not CFG.shockwaves_enabled:
		return
	if not is_instance_valid(_tracked_mine):
		return
	var world_pos := Vector2.ZERO
	if typeof(pos) == TYPE_VECTOR2:
		world_pos = pos
	elif typeof(pos) == TYPE_VECTOR2I:
		world_pos = Vector2(float(pos.x) * 16.0, float(pos.y) * 16.0)
	else:
		return

	var vp: Viewport = get_viewport()
	if not vp:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var screen_pt: Vector2 = vp.get_canvas_transform() * world_pos
	var uv := Vector2(screen_pt.x / vp_size.x, screen_pt.y / vp_size.y)
	if uv.x < -0.35 or uv.x > 1.35 or uv.y < -0.35 or uv.y > 1.35:
		return

	var rad_f: float = maxf(2.0, float(radius))
	var amp: float = clampf(0.45 + rad_f * 0.055, 0.45, 1.35)

	var slot_idx: int = 0
	var max_t: float = -1.0
	for i in range(4):
		var st: float = float(_shocks[i]["t"])
		if st >= 1.0:
			slot_idx = i
			break
		if st > max_t:
			max_t = st
			slot_idx = i

	_shocks[slot_idx] = {"uv": uv, "t": 0.005, "amp": amp}
	_cam_shake_amp = clampf(_cam_shake_amp + rad_f * 0.22, 0.0, 5.2)

	if CFG.headlamp_enabled and is_instance_valid(_flash_light):
		_flash_light.global_position = world_pos
		_flash_light.texture_scale = clampf(1.4 + rad_f * 0.14, 1.4, 4.5)
		_flash_energy = clampf(1.10 + rad_f * 0.05, 1.10, 2.2)
		_flash_light.energy = _flash_energy
		_flash_light.visible = true

func apply_settings() -> void:
	CFG.ensure_loaded()
	var want_ui: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_ui_enabled
	var want_art: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
	UI_THEME.apply_global_theme(want_ui)
	ICON_REMASTER.apply_all(want_art)
	_apply_fps_and_vsync()
	_apply_world_environment()
	_apply_shader_uniforms()
	_apply_scene_fx_state()
	if is_instance_valid(_tracked_scene):
		MENU_FX.apply_to_scene(_tracked_scene, _mote_tex)
		UI_THEME.enhance_ui_subtree(_tracked_scene, want_ui)
	if is_instance_valid(_tracked_mine):
		MENU_FX.apply_mine_sky_panorama(_tracked_mine)
		TILE_REMASTER.apply_to_mine(_tracked_mine, want_art, want_art and CFG.hd_tilemap_shader)
		_refresh_all_chunk_materials()

func _apply_fps_and_vsync() -> void:
	Engine.max_fps = CFG.fps_cap
	var vsync_mode: int = DisplayServer.VSYNC_ENABLED if CFG.vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)

func _apply_world_environment() -> void:
	if not Game:
		return
	var we: Node = Game.get_node_or_null("WorldEnvironment")
	if not (we is WorldEnvironment):
		return
	var env: Environment = (we as WorldEnvironment).environment
	if not env:
		return

	if not _vanilla_env_saved:
		_vanilla_env_saved = true
		_vanilla_env_state = {
			"background_mode": env.background_mode,
			"background_canvas_max_layer": env.background_canvas_max_layer,
			"tonemap_mode": env.tonemap_mode,
			"tonemap_exposure": env.tonemap_exposure,
			"tonemap_white": env.tonemap_white,
			"glow_enabled": env.glow_enabled,
			"glow_intensity": env.glow_intensity,
			"glow_strength": env.glow_strength,
			"glow_bloom": env.glow_bloom,
			"glow_blend_mode": env.glow_blend_mode,
			"glow_hdr_threshold": env.glow_hdr_threshold,
			"glow_hdr_scale": env.glow_hdr_scale,
			"adjustment_enabled": env.adjustment_enabled,
			"adjustment_brightness": env.adjustment_brightness,
			"adjustment_contrast": env.adjustment_contrast,
			"adjustment_saturation": env.adjustment_saturation
		}

	var in_mine: bool = is_instance_valid(_tracked_mine)
	if CFG.preset == CFG.PRESET_VANILLA_OFF or not in_mine:
		env.background_mode = int(_vanilla_env_state["background_mode"])
		env.background_canvas_max_layer = int(_vanilla_env_state["background_canvas_max_layer"])
		env.tonemap_mode = int(_vanilla_env_state["tonemap_mode"])
		env.tonemap_exposure = float(_vanilla_env_state["tonemap_exposure"])
		env.tonemap_white = float(_vanilla_env_state["tonemap_white"])
		env.glow_enabled = false
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.0
		env.adjustment_contrast = 1.0 if CFG.preset == CFG.PRESET_VANILLA_OFF else 1.03
		env.adjustment_saturation = 1.0 if CFG.preset == CFG.PRESET_VANILLA_OFF else 1.05
		return

	# Active MineRegion: Hardware Vulkan Forward+ HDR Glow & ACES on Layer 0 only (HUD crisp!)
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = 0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.tonemap_white = 4.0

	var b: float = CFG.bloom_intensity
	env.glow_enabled = b > 0.01
	env.glow_normalized = false
	env.glow_intensity = b
	env.glow_strength = 0.85
	env.glow_bloom = clampf(b * 0.20, 0.0, 0.25)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 0.94
	env.glow_hdr_scale = 1.45
	env.set_glow_level(0, 0.20)
	env.set_glow_level(1, 0.42)
	env.set_glow_level(2, 0.72)
	env.set_glow_level(3, 0.50)
	env.set_glow_level(4, 0.24)
	env.set_glow_level(5, 0.10)

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.00
	env.adjustment_contrast = CFG.contrast
	env.adjustment_saturation = CFG.saturation

func _apply_shader_uniforms() -> void:
	if _post_mat:
		_post_mat.set_shader_parameter("atmosphere_strength", CFG.atmosphere_strength)
		_post_mat.set_shader_parameter("vignette_strength", CFG.vignette_strength)
		_post_mat.set_shader_parameter("headlamp_strength", CFG.headlamp_energy if CFG.headlamp_enabled else 0.0)
		_post_mat.set_shader_parameter("sharp_strength", 0.28 if CFG.sharp_pixel_aa else 0.0)
	var tm_mat: ShaderMaterial = ASSETS.get_tilemap_hd_material()
	if tm_mat:
		tm_mat.set_shader_parameter("relief_strength", 0.62 if CFG.hd_tilemap_shader else 0.0)
		tm_mat.set_shader_parameter("ore_shimmer", 0.68 if CFG.hd_tilemap_shader else 0.0)
		tm_mat.set_shader_parameter("hd_inlay_enabled", 1.0 if (CFG.preset != CFG.PRESET_VANILLA_OFF and CFG.hd_art_enabled and CFG.hd_tilemap_shader) else 0.0)

func _apply_scene_fx_state() -> void:
	var off: bool = (CFG.preset == CFG.PRESET_VANILLA_OFF)
	var in_mine: bool = is_instance_valid(_tracked_mine) and is_instance_valid(_tracked_player)
	if is_instance_valid(_post_layer):
		_post_layer.visible = (not off) and in_mine
	if is_instance_valid(_headlamp_light):
		_headlamp_light.enabled = (not off) and CFG.headlamp_enabled
		_headlamp_light.energy = CFG.headlamp_energy * 0.36
	if is_instance_valid(_particles):
		var want_p: bool = (not off) and CFG.particles_enabled and in_mine
		_particles.visible = want_p
		_particles.emitting = want_p
		var target_amt: int = 120 if CFG.preset == CFG.PRESET_ULTRA else (75 if CFG.preset == CFG.PRESET_HIGH else 45)
		if _particles.amount != target_amt:
			_particles.amount = target_amt

func _on_chunk_added(child: Node) -> void:
	if child is TileMapChunk:
		var use_hd: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_tilemap_shader
		(child as CanvasItem).material = ASSETS.get_tilemap_hd_material() if use_hd else null

func _on_loot_drop_spawned(child: Node) -> void:
	if is_instance_valid(child):
		ICON_REMASTER.normalize_pickup_sprites.call_deferred(child)

func _on_mine_child_spawned(child: Node) -> void:
	if is_instance_valid(child):
		if "destination_coords" in child and (child is CanvasItem):
			(child as CanvasItem).modulate.a = 0.38
		ICON_REMASTER.normalize_world_item_node.call_deferred(child)

func _refresh_all_chunk_materials() -> void:
	if not is_instance_valid(_tracked_chunks_parent):
		return
	var use_hd: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_tilemap_shader
	var mat: Material = ASSETS.get_tilemap_hd_material() if use_hd else null
	for child in _tracked_chunks_parent.get_children():
		if child is TileMapChunk:
			(child as CanvasItem).material = mat

func _attach_mine_fx(mine: Node, player: Node2D) -> void:
	_tracked_mine = mine
	_tracked_player = player
	_smooth_depth = 0.0

	# Upgrade surface ParallaxBackground with Nano Banana HD Sky Panorama + HD Gem & Layer-Border TileSet
	MENU_FX.apply_mine_sky_panorama(mine)
	var want_art_tiles: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
	TILE_REMASTER.apply_to_mine(mine, want_art_tiles, want_art_tiles and CFG.hd_tilemap_shader)

	# Attach GPU HD-2D Relief & Crystalline Ore Shimmer shader to every TileMapChunk
	var tm = mine.get_node_or_null("TileMapManager")
	if is_instance_valid(tm) and ("chunks" in tm) and is_instance_valid(tm.chunks):
		_tracked_chunks_parent = tm.chunks
		if not _tracked_chunks_parent.is_connected("child_entered_tree", _on_chunk_added):
			_tracked_chunks_parent.connect("child_entered_tree", _on_chunk_added)
		_refresh_all_chunk_materials()

	# Hook-independent O(1) SceneTree listener so 128x128 HD ore pickups & FlyingItems ALWAYS scale cleanly (even if Stockpile is nested inside a sub-node!)
	if not mine.is_connected("child_entered_tree", _on_mine_child_spawned):
		mine.connect("child_entered_tree", _on_mine_child_spawned)
	var sp_node = mine.find_child("*Stockpile*", true, false)
	if is_instance_valid(sp_node) and is_instance_valid(sp_node.get_parent()) and sp_node.get_parent() != mine:
		var sp_parent: Node = sp_node.get_parent()
		if not sp_parent.is_connected("child_entered_tree", _on_mine_child_spawned):
			sp_parent.connect("child_entered_tree", _on_mine_child_spawned)
	var ld_container = mine.find_child("LootDrops", true, false)
	if is_instance_valid(ld_container):
		if ld_container is CanvasItem and want_art_tiles:
			(ld_container as CanvasItem).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if not ld_container.is_connected("child_entered_tree", _on_loot_drop_spawned):
			ld_container.connect("child_entered_tree", _on_loot_drop_spawned)
	ICON_REMASTER.normalize_player_equipped_sprite.call_deferred(player)

	# 1. Dynamic Hardware PointLight2D Miner Headlamp
	if not is_instance_valid(_headlamp_light) or _headlamp_light.get_parent() != player:
		if is_instance_valid(_headlamp_light):
			_headlamp_light.queue_free()
		_headlamp_light = PointLight2D.new()
		_headlamp_light.name = "VisualOverhaulHeadlamp"
		_headlamp_light.texture = _light_tex
		_headlamp_light.texture_scale = 1.60
		_headlamp_light.color = Color(1.0, 0.90, 0.70, 1.0)
		_headlamp_light.energy = CFG.headlamp_energy * 0.36
		_headlamp_light.blend_mode = Light2D.BLEND_MODE_ADD
		_headlamp_light.position = Vector2(0.0, -8.0)
		player.add_child(_headlamp_light)

	# 2. Pooled Hardware PointLight2D Blast Flash Light
	if not is_instance_valid(_flash_light) or _flash_light.get_parent() != mine:
		if is_instance_valid(_flash_light):
			_flash_light.queue_free()
		_flash_light = PointLight2D.new()
		_flash_light.name = "VisualOverhaulBlastLight"
		_flash_light.texture = _light_tex
		_flash_light.texture_scale = 2.2
		_flash_light.color = Color(1.0, 0.72, 0.35, 1.0)
		_flash_light.energy = 0.0
		_flash_light.blend_mode = Light2D.BLEND_MODE_ADD
		_flash_light.visible = false
		mine.add_child(_flash_light)

	# 3. 100% GPU Compute Atmospheric Motes / Embers / Crystal Sparkles
	if not is_instance_valid(_particles) or _particles.get_parent() != mine:
		if is_instance_valid(_particles):
			_particles.queue_free()
		_particles = GPUParticles2D.new()
		_particles.name = "VisualOverhaulGPUMotes"
		_particles.z_index = 25
		_particles.amount = 120
		_particles.lifetime = 4.2
		_particles.preprocess = 1.5
		_particles.texture = _mote_tex
		_particles.visibility_rect = Rect2(-520.0, -360.0, 1040.0, 720.0)

		_particle_mat = ParticleProcessMaterial.new()
		_particle_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		_particle_mat.emission_box_extents = Vector3(340.0, 220.0, 1.0)
		_particle_mat.direction = Vector3(0.0, -1.0, 0.0)
		_particle_mat.spread = 180.0
		_particle_mat.initial_velocity_min = 4.0
		_particle_mat.initial_velocity_max = 18.0
		_particle_mat.gravity = Vector3(0.0, -4.5, 0.0)
		_particle_mat.scale_min = 0.09
		_particle_mat.scale_max = 0.24
		_particle_mat.color = Color(1.15, 1.08, 0.85, 0.55)

		var alpha_grad := Gradient.new()
		alpha_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		alpha_grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.75),
			Color(1.0, 1.0, 1.0, 0.65),
			Color(1.0, 1.0, 1.0, 0.0)
		])
		var color_ramp := GradientTexture1D.new()
		color_ramp.gradient = alpha_grad
		_particle_mat.color_ramp = color_ramp

		_particles.process_material = _particle_mat
		mine.add_child(_particles)

	_apply_world_environment()
	_apply_scene_fx_state()

func _process(delta: float) -> void:
	var cur_node: Node = null
	if Game and ("current_node" in Game) and is_instance_valid(Game.current_node):
		cur_node = Game.current_node

	# Detect stage changes (MainMenu, EndOfDayOverlay2, MineRegion, GameOver)
	if cur_node != _tracked_scene:
		_tracked_scene = cur_node
		if is_instance_valid(cur_node):
			if cur_node is MineRegion:
				_highest_biome_idx = 0
				var p: Node = cur_node.get_node_or_null("Player")
				if p is Node2D:
					_attach_mine_fx(cur_node, p as Node2D)
				else:
					_tracked_mine = null
					_tracked_player = null
					_tracked_chunks_parent = null
					_apply_world_environment()
					_apply_scene_fx_state()
				var want_ui_m: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_ui_enabled
				var want_art_m: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
				ICON_REMASTER.apply_all.call_deferred(want_art_m)
				ICON_REMASTER.normalize_all_mine_pickups.call_deferred(cur_node)
				UI_THEME.enhance_ui_subtree.call_deferred(cur_node, want_ui_m)
			else:
				_tracked_mine = null
				_tracked_player = null
				_tracked_chunks_parent = null
				_apply_world_environment()
				_apply_scene_fx_state()
				MENU_FX.apply_to_scene.call_deferred(cur_node, _mote_tex)
				var want_ui_o: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_ui_enabled
				var want_art_o: bool = (CFG.preset != CFG.PRESET_VANILLA_OFF) and CFG.hd_art_enabled
				ICON_REMASTER.apply_all.call_deferred(want_art_o)
				UI_THEME.enhance_ui_subtree.call_deferred(cur_node, want_ui_o)
		else:
			_tracked_mine = null
			_tracked_player = null
			_tracked_chunks_parent = null
			_apply_world_environment()
			_apply_scene_fx_state()

	# Periodic lightweight pass (1.2s) to style dynamically spawned shop cards, tooltips & popups
	if CFG.preset != CFG.PRESET_VANILLA_OFF and CFG.hd_ui_enabled and is_instance_valid(_tracked_scene):
		_ui_scan_timer += delta
		if _ui_scan_timer >= 0.45:
			_ui_scan_timer = 0.0
			UI_THEME.enhance_ui_subtree(_tracked_scene, true)
			if is_instance_valid(_tracked_mine) and CFG.hd_art_enabled:
				MENU_FX._apply_surface_hd_props(_tracked_mine, true)
			elif not is_instance_valid(_tracked_mine) and CFG.hd_art_enabled:
				ICON_REMASTER._apply_worlds(true)
			# Hide MainMenu subtitle pill whenever ProfessionSelect / LevelSelect / submenus cover MainMenuScreen
			var badge = _tracked_scene.get_node_or_null("RemasteredTitleSubtitle")
			var mms = _tracked_scene.get_node_or_null("MainMenuScreen")
			if is_instance_valid(badge) and is_instance_valid(mms):
				badge.visible = CFG.hd_art_enabled and mms.visible

	if CFG.preset == CFG.PRESET_VANILLA_OFF:
		return

	if not is_instance_valid(_tracked_mine) or not is_instance_valid(_tracked_player):
		return

	if "equipped_item_sprite" in _tracked_player and is_instance_valid(_tracked_player.equipped_item_sprite):
		var eq_tex: Texture2D = _tracked_player.equipped_item_sprite.texture
		if eq_tex != null and not ("source_texture" in eq_tex) and (eq_tex.get_width() > 22 or eq_tex.get_height() > 22):
			ICON_REMASTER.normalize_player_equipped_sprite(_tracked_player)

	var vp: Viewport = get_viewport()
	if not vp:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	# Update HD TileMap shader headlamp world position for real-time rock bevel & gem shimmer!
	if CFG.hd_tilemap_shader:
		ASSETS.get_tilemap_hd_material().set_shader_parameter("headlamp_world", _tracked_player.global_position + Vector2(0.0, -8.0))

	# Dynamic Day -> Golden-Hour -> Starlit Dusk shift progression on the surface sky & lanterns!
	if Gvars and ("secondsLeft" in Gvars) and ("secondsPerRound" in Gvars) and float(Gvars.secondsPerRound) > 0.0:
		var s_ratio: float = float(Gvars.secondsLeft) / float(Gvars.secondsPerRound)
		MENU_FX.update_sky_time_of_day(_tracked_mine, s_ratio, _light_tex)

	# Subterranean Depth Biome milestone discovery banner
	var depth_m: int = int(maxf(0.0, _tracked_player.global_position.y) / 16.0)
	for b_idx in range(BIOME_TIERS.size() - 1, 0, -1):
		if depth_m >= int(BIOME_TIERS[b_idx]["min_m"]):
			if b_idx > _highest_biome_idx:
				_highest_biome_idx = b_idx
				if is_instance_valid(_biome_banner):
					var bd: Dictionary = BIOME_TIERS[b_idx]
					_biome_title_lbl.text = "✦  " + str(bd["title"]) + "  (%dm)  ✦" % depth_m
					_biome_title_lbl.add_theme_color_override("font_color", bd["col"])
					_biome_sub_lbl.text = str(bd["sub"])
					_biome_banner.modulate.a = 1.0
					_biome_banner.visible = true
					_biome_banner_timer = 2.8
			break

	if _biome_banner_timer > 0.0 and is_instance_valid(_biome_banner):
		_biome_banner_timer -= delta
		if _biome_banner_timer <= 0.0:
			_biome_banner.visible = false
		elif _biome_banner_timer < 0.65:
			_biome_banner.modulate.a = _biome_banner_timer / 0.65

	# Tactile explosion micro-trauma on CameraMain (decays cleanly to zero!)
	if _cam_shake_amp > 0.02:
		_cam_shake_amp = maxf(0.0, _cam_shake_amp - delta * 18.0)
		_cam_shake_phase += delta * 46.0
		var cam = _tracked_mine.get_node_or_null("CameraMain")
		if is_instance_valid(cam) and cam is Camera2D:
			(cam as Camera2D).offset = Vector2(cos(_cam_shake_phase), sin(_cam_shake_phase * 1.3)) * _cam_shake_amp
	elif _cam_shake_amp > 0.0:
		_cam_shake_amp = 0.0
		var cam_rst = _tracked_mine.get_node_or_null("CameraMain")
		if is_instance_valid(cam_rst) and cam_rst is Camera2D:
			(cam_rst as Camera2D).offset = Vector2.ZERO

	var depth_px: float = maxf(0.0, _tracked_player.global_position.y + 40.0)
	var target_depth: float = clampf(depth_px / 3400.0, 0.0, 1.0)
	_smooth_depth = lerpf(_smooth_depth, target_depth, minf(1.0, delta * 3.5))

	var player_screen: Vector2 = vp.get_canvas_transform() * (_tracked_player.global_position + Vector2(0.0, -8.0))
	var p_uv := Vector2(
		clampf(player_screen.x / vp_size.x, -0.2, 1.2),
		clampf(player_screen.y / vp_size.y, -0.2, 1.2)
	)
	var mouse_pos: Vector2 = vp.get_mouse_position()
	var raw_aim: Vector2 = mouse_pos - player_screen
	if raw_aim.length_squared() > 4.0:
		_smooth_aim = _smooth_aim.lerp(raw_aim.normalized(), minf(1.0, delta * 14.0)).normalized()

	for i in range(4):
		var s: Dictionary = _shocks[i]
		var t: float = float(s["t"])
		if t < 1.0:
			t += delta * 2.15
			s["t"] = t
			if t >= 1.0:
				s["amp"] = 0.0
		var uv_i: Vector2 = s["uv"]
		_post_mat.set_shader_parameter("shock" + str(i), Vector4(uv_i.x, uv_i.y, t, float(s["amp"])))

	if _flash_energy > 0.005 and is_instance_valid(_flash_light):
		_flash_energy = maxf(0.0, _flash_energy - delta * 6.5)
		_flash_light.energy = _flash_energy
		if _flash_energy <= 0.005:
			_flash_light.visible = false

	_post_mat.set_shader_parameter("depth_norm", _smooth_depth)
	_post_mat.set_shader_parameter("aspect_ratio", vp_size.x / vp_size.y)
	_post_mat.set_shader_parameter("player_uv", p_uv)
	_post_mat.set_shader_parameter("aim_dir", _smooth_aim)

	if is_instance_valid(_particles) and _particles.visible:
		_particles.global_position = _tracked_player.global_position
		if _particle_mat:
			var mote_col: Color
			if _smooth_depth < 0.18:
				mote_col = Color(1.20, 1.10, 0.80, 0.45)
			elif _smooth_depth < 0.45:
				mote_col = Color(0.65, 1.15, 1.25, 0.55)
			elif _smooth_depth < 0.72:
				mote_col = Color(1.45, 0.78, 0.35, 0.68)
			else:
				mote_col = Color(1.15, 0.65, 1.55, 0.68)
			_particle_mat.color = _particle_mat.color.lerp(mote_col, minf(1.0, delta * 2.0))
			_particle_mat.gravity = Vector3(0.0, -14.0 if _smooth_depth >= 0.45 else -4.5, 0.0)

	if is_instance_valid(_headlamp_light) and _headlamp_light.enabled:
		var underground_boost: float = 0.20 + 0.34 * smoothstep(0.05, 0.35, _smooth_depth)
		_headlamp_light.energy = CFG.headlamp_energy * underground_boost
