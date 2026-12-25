class_name VisualAssets
extends RefCounted

const BASE_DIR := "res://mods-unpacked/gareth-visual_overhaul_mod/assets/"

const TILEMAP_HD_SHADER_CODE := """
shader_type canvas_item;

uniform sampler2D hd_ore_inlay : filter_linear, repeat_disable;
uniform float hd_inlay_enabled = 1.0;
uniform float relief_strength : hint_range(0.0, 1.0) = 0.62;
uniform float ore_shimmer : hint_range(0.0, 1.0) = 0.68;
uniform vec2 headlamp_world = vec2(0.0, 0.0);

varying vec2 v_world_pos;
varying vec4 v_modulate;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_modulate = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a < 0.05) {
		discard;
	}
	vec3 col = base.rgb;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float inlay_mask = 0.0;

	// Composite razor-sharp 64x64 HD Gem & Mineral Inlay inside the native Rock Layer Border!
	if (hd_inlay_enabled > 0.5) {
		ivec2 tsize = textureSize(TEXTURE, 0);
		if (tsize.x >= 128 && tsize.y >= 80) {
			vec4 sig = texelFetch(TEXTURE, ivec2(0, 64), 0);
			if (abs(sig.r - 0.05098) < 0.025 && abs(sig.g - 0.85098) < 0.025 && abs(sig.b - 0.75686) < 0.025) {
				vec2 tex_px = UV * vec2(tsize);
				vec2 cell_id = floor(tex_px / 16.0);
				if (cell_id.x >= 0.0 && cell_id.x < 8.0 && cell_id.y >= 0.0 && cell_id.y < 6.0) {
					vec2 sub_uv = clamp(fract(tex_px / 16.0), vec2(0.5 / 64.0), vec2(1.0 - 0.5 / 64.0));
					vec2 inlay_uv = (cell_id + sub_uv) / vec2(8.0, 6.0);
					vec4 inlay = texture(hd_ore_inlay, inlay_uv);
					col = mix(col, inlay.rgb, inlay.a);
					inlay_mask = smoothstep(0.62, 0.96, inlay.a);
				}
			}
		}
	}

	// Real-time 3D stone bevel normal synthesized from pixel-art luminance slope
	float c_l = dot(texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb, vec3(0.299, 0.587, 0.114));
	float c_r = dot(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb, vec3(0.299, 0.587, 0.114));
	float c_u = dot(texture(TEXTURE, UV - vec2(0.0, px.y)).rgb, vec3(0.299, 0.587, 0.114));
	float c_d = dot(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb, vec3(0.299, 0.587, 0.114));
	vec3 nrm = normalize(vec3((c_l - c_r) * 2.2, (c_u - c_d) * 2.2, 1.0));
	nrm = normalize(mix(nrm, vec3(0.0, 0.0, 1.0), inlay_mask * 0.82));

	// Subtle world-space stone micro-grain on rock borders while keeping cut gems glass-smooth
	vec2 wp = v_world_pos * 0.5;
	float grain = fract(sin(dot(floor(wp), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;

	// Dynamic directional light from miner headlamp position
	vec3 l_dir = normalize(vec3(headlamp_world - v_world_pos, 108.0));
	float diff = clamp(dot(nrm, l_dir), 0.45, 1.24);

	// Detect colorful/bright ore & crystal veins vs matte rock
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c > 0.001) ? ((max_c - min_c) / max_c) : 0.0;
	float is_ore = max(inlay_mask * 0.88, smoothstep(0.26, 0.64, sat) * smoothstep(0.26, 0.70, max_c));

	// Subtle animated crystalline glint on gems & veins near the headlamp
	float h_dist = length(headlamp_world - v_world_pos);
	float near_lamp = exp(-h_dist * 0.0042);
	float wave = sin(v_world_pos.x * 0.11 + v_world_pos.y * 0.09 + TIME * 2.6);
	float glint = pow(max(0.0, wave), 8.0) * is_ore * ore_shimmer * (0.18 + 0.52 * near_lamp);

	// Crisp specular bevel rim on rock edges & crystal facets
	float spec = pow(max(0.0, dot(nrm, normalize(l_dir + vec3(0.0, 0.0, 1.0)))), 10.0) * (0.05 + 0.24 * is_ore) * near_lamp;

	vec3 lit = col * mix(1.0, diff, relief_strength * 0.48 * (1.0 - inlay_mask * 0.65));
	lit += col * (grain * 0.07 * relief_strength * (1.0 - max(is_ore * 0.5, inlay_mask * 0.90)));
	lit += vec3(1.0, 0.96, 0.88) * (spec + glint * 0.42);
	lit += col * (glint * 0.48);

	COLOR = vec4(max(lit, vec3(0.0)), base.a) * v_modulate;
}
"""

static var _tex_cache: Dictionary = {}
static var _tilemap_mat: ShaderMaterial = null

static func get_texture(filename: String) -> Texture2D:
	if _tex_cache.has(filename):
		return _tex_cache[filename]
	var full_path: String = BASE_DIR + filename
	if not FileAccess.file_exists(full_path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(full_path)
	if bytes.size() < 16:
		return null
	var img := Image.new()
	var err: int = ERR_FILE_CORRUPT
	if filename.to_lower().ends_with(".png"):
		err = img.load_png_from_buffer(bytes)
	else:
		err = img.load_jpg_from_buffer(bytes)
	if err != OK:
		return null
	if not filename.begins_with("tiles/"):
		img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[filename] = tex
	return tex

static func get_tilemap_hd_material() -> ShaderMaterial:
	if _tilemap_mat == null:
		var sh := Shader.new()
		sh.code = TILEMAP_HD_SHADER_CODE
		_tilemap_mat = ShaderMaterial.new()
		_tilemap_mat.shader = sh
		var inlay_tex: Texture2D = get_texture("tiles/hd_ore_inlay_atlas.png")
		if inlay_tex != null:
			_tilemap_mat.set_shader_parameter("hd_ore_inlay", inlay_tex)
	return _tilemap_mat
