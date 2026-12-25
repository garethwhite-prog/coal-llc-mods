class_name DroneTextureFactory
extends RefCounted

const MINER_PNG := "res://mods-unpacked/gareth-drone_workforce_mod/assets/hd_miner_drone.png"
const CARGO_PNG := "res://mods-unpacked/gareth-drone_workforce_mod/assets/hd_cargo_drone.png"

static var _miner_tex_cache: Texture2D = null
static var _cargo_tex_cache: Texture2D = null

static func _load_png_buffered(path: String) -> ImageTexture:
	if not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 16:
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) == OK:
		return ImageTexture.create_from_image(img)
	return null

static func create_miner_drone_texture() -> Texture2D:
	if _miner_tex_cache != null:
		return _miner_tex_cache
	_miner_tex_cache = _load_png_buffered(MINER_PNG)
	if _miner_tex_cache != null:
		return _miner_tex_cache
	var img := Image.create(32, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.25, 0.28, 0.32, 1.0))
	_miner_tex_cache = ImageTexture.create_from_image(img)
	return _miner_tex_cache

static func create_cargo_drone_texture() -> Texture2D:
	if _cargo_tex_cache != null:
		return _cargo_tex_cache
	_cargo_tex_cache = _load_png_buffered(CARGO_PNG)
	if _cargo_tex_cache != null:
		return _cargo_tex_cache
	var img := Image.create(36, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.85, 0.55, 0.15, 1.0))
	_cargo_tex_cache = ImageTexture.create_from_image(img)
	return _cargo_tex_cache
