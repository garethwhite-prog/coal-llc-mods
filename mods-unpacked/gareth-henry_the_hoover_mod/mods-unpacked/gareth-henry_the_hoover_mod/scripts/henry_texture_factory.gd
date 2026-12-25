class_name HenryTextureFactory
extends RefCounted

const HENRY_PNG := "res://mods-unpacked/gareth-henry_the_hoover_mod/assets/hd_henry_hoover.png"

static var _tier_tex_cache: Dictionary = {}
static var _base_img_cache: Image = null
static var _base_checked: bool = false

static func _load_base_image() -> Image:
	if _base_checked:
		return _base_img_cache
	_base_checked = true
	if FileAccess.file_exists(HENRY_PNG):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(HENRY_PNG)
		if bytes.size() >= 16:
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				_base_img_cache = img
	return _base_img_cache

static func _recolor_red_body(src: Image, target_hue: float) -> Image:
	var img: Image = src.duplicate()
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			# Only recolor vibrant red canister pixels (preserving black hat, white eyes, brass nozzle)
			if c.r > 0.35 and (c.r - maxf(c.g, c.b)) > 0.18:
				var shifted := Color.from_hsv(target_hue, c.s, c.v, c.a)
				img.set_pixel(x, y, shifted)
	return img

static func apply_henry_skin(sprite: Sprite2D, tier: int) -> void:
	if not is_instance_valid(sprite):
		return
	var clamped_tier: int = clampi(tier, 1, 5)
	if not _tier_tex_cache.has(clamped_tier):
		var base_img: Image = _load_base_image()
		if base_img != null:
			var tier_img: Image = base_img
			match clamped_tier:
				2: tier_img = _recolor_red_body(base_img, 0.91) # Hetty Pink
				3: tier_img = _recolor_red_body(base_img, 0.59) # Harry Blue
				4: tier_img = _recolor_red_body(base_img, 0.36) # George Green
				5: tier_img = _recolor_red_body(base_img, 0.13) # Charles Yellow
			_tier_tex_cache[clamped_tier] = ImageTexture.create_from_image(tier_img)
		else:
			var fallback := Image.create(32, 32, false, Image.FORMAT_RGBA8)
			fallback.fill(Color(0.88, 0.12, 0.14, 1.0))
			_tier_tex_cache[clamped_tier] = ImageTexture.create_from_image(fallback)

	var tex: Texture2D = _tier_tex_cache[clamped_tier]
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if tex and tex.get_width() > 64:
		var sc: float = 34.0 / float(tex.get_width())
		sprite.scale = Vector2(sc, sc)
		sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.42)
	else:
		sprite.offset = Vector2(0.0, -16.0)
