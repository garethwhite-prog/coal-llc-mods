class_name DroneTextureFactory
extends RefCounted

static var _miner_tex_cache: ImageTexture = null
static var _cargo_tex_cache: ImageTexture = null

static func create_miner_drone_texture() -> ImageTexture:
	if _miner_tex_cache != null:
		return _miner_tex_cache
	var img := Image.create(32, 24, false, Image.FORMAT_RGBA8)
	var body := Color(0.25, 0.28, 0.32, 1.0)
	var rotor := Color(0.70, 0.75, 0.80, 0.9)
	var light := Color(0.20, 0.85, 1.00, 1.0)
	var motor := Color(0.12, 0.14, 0.16, 1.0)

	for x in range(32):
		for y in range(24):
			if (y in range(9, 17) and x in range(10, 22)):
				img.set_pixel(x, y, body)
			if y in range(12, 15) and x in range(20, 24):
				img.set_pixel(x, y, light)
			if (y in range(7, 10) and (x in range(4, 11) or x in range(21, 28))):
				img.set_pixel(x, y, motor)
			if (y == 6 and (x in range(1, 13) or x in range(19, 31))):
				img.set_pixel(x, y, rotor)
	_miner_tex_cache = ImageTexture.create_from_image(img)
	return _miner_tex_cache

static func create_cargo_drone_texture() -> ImageTexture:
	if _cargo_tex_cache != null:
		return _cargo_tex_cache
	var img := Image.create(36, 28, false, Image.FORMAT_RGBA8)
	var body := Color(0.85, 0.55, 0.15, 1.0)
	var frame := Color(0.20, 0.22, 0.25, 1.0)
	var rotor := Color(0.75, 0.80, 0.85, 0.85)
	var magnet := Color(0.90, 0.15, 0.15, 1.0)

	for x in range(36):
		for y in range(28):
			if (y in range(9, 18) and x in range(10, 26)):
				img.set_pixel(x, y, body)
			if (y in range(7, 11) and (x in range(4, 12) or x in range(24, 32))):
				img.set_pixel(x, y, frame)
			if (y == 6 and (x in range(1, 14) or x in range(22, 35))):
				img.set_pixel(x, y, rotor)
			if (y in range(18, 23) and x in range(15, 21)):
				img.set_pixel(x, y, magnet)
	_cargo_tex_cache = ImageTexture.create_from_image(img)
	return _cargo_tex_cache
