class_name VisualTileRemaster
extends RefCounted

const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")

const ROCK_SOURCE_IDS: Array[int] = [0, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]

const ORE_CELLS: Array[Vector2i] = [
	# Coal (4 variants)
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
	# Gold, Iron
	Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
	# Copper, Silver
	Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1),
	# Amethyst, Diamond, Ruby
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2),
	# Emerald, Pink Diamond, Sapphire
	Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3),
	# Spinel, Uranium, Moonstone, Onyx
	Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
	Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5)
]

static var _orig_textures: Dictionary = {}
static var _cached_textures: Dictionary = {}
static var _inlay_16_img: Image = null

static func _get_downsampled_inlay_16() -> Image:
	if _inlay_16_img != null:
		return _inlay_16_img
	var tex: Texture2D = ASSETS.get_texture("tiles/hd_ore_inlay_atlas.png")
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return null
	var copy := img.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	copy.convert(Image.FORMAT_RGBA8)
	copy.resize(128, 96, Image.INTERPOLATE_LANCZOS)
	_inlay_16_img = copy
	return _inlay_16_img

static func apply_to_mine(mine: Node, enable_hd_art: bool, shader_active: bool) -> void:
	if not is_instance_valid(mine):
		return
	var seen_ts: Dictionary = {}
	var tm = mine.get_node_or_null("TileMapManager")
	if is_instance_valid(tm):
		if ("tile_set" in tm) and tm.tile_set != null:
			var ts0: TileSet = tm.tile_set
			seen_ts[ts0.get_instance_id()] = ts0
		if ("chunks" in tm) and is_instance_valid(tm.chunks):
			for ch in tm.chunks.get_children():
				if ("tile_set" in ch) and ch.tile_set != null:
					var ts1: TileSet = ch.tile_set
					seen_ts[ts1.get_instance_id()] = ts1
					break
		if seen_ts.is_empty() and ("TILE_MAP_CHUNK" in tm) and tm.TILE_MAP_CHUNK != null:
			var temp_chunk = tm.TILE_MAP_CHUNK.instantiate()
			if temp_chunk:
				if ("tile_set" in temp_chunk) and temp_chunk.tile_set != null:
					var ts2: TileSet = temp_chunk.tile_set
					seen_ts[ts2.get_instance_id()] = ts2
				temp_chunk.free()

	for ts_key in seen_ts.keys():
		apply_to_tileset(seen_ts[ts_key], enable_hd_art, shader_active)

static func apply_to_tileset(ts: TileSet, enable_hd_art: bool, shader_active: bool) -> void:
	if ts == null:
		return
	var ts_id: int = ts.get_instance_id()
	var mode_tag: String = "shader" if shader_active else "baked16"

	for src_id in ROCK_SOURCE_IDS:
		if not ts.has_source(src_id):
			continue
		var src = ts.get_source(src_id)
		if not (src is TileSetAtlasSource):
			continue
		var atlas_src := src as TileSetAtlasSource
		if atlas_src.texture == null:
			continue

		var orig_key: String = "%d_%d" % [ts_id, src_id]
		if not _orig_textures.has(orig_key):
			_orig_textures[orig_key] = atlas_src.texture

		if not enable_hd_art:
			atlas_src.texture = _orig_textures[orig_key]
			continue

		var cache_key: String = "%s_%s" % [orig_key, mode_tag]
		if _cached_textures.has(cache_key):
			atlas_src.texture = _cached_textures[cache_key]
			continue

		var base_tex: Texture2D = _orig_textures[orig_key]
		var img: Image = base_tex.get_image()
		if img == null:
			continue
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() < 128 or img.get_height() < 96:
			continue

		var src_copy := img.duplicate() as Image
		var inlay16: Image = _get_downsampled_inlay_16()

		# Replace every ore/gem cell's background with clean speck-free BASIC rock from the same layer,
		# and ALWAYS bake the vivid sculpted gem/ore inlay onto the tile so ores are 100% visible on every GPU/chunk!
		for cell in ORE_CELLS:
			var basic_col: int = (cell.x + cell.y) % 4
			var dst_pos := Vector2i(cell.x * 16, cell.y * 16)
			img.blit_rect(src_copy, Rect2i(basic_col * 16, 0, 16, 16), dst_pos)
			if inlay16 != null:
				img.blend_rect(inlay16, Rect2i(cell.x * 16, cell.y * 16, 16, 16), dst_pos)

		if shader_active:
			# 1-pixel invisible signature in unused cell (0, 4) so the HD TileMap shader identifies rock layer sheets in O(1)
			img.set_pixel(0, 64, Color(13.0 / 255.0, 217.0 / 255.0, 193.0 / 255.0, 2.0 / 255.0))

		var new_tex := ImageTexture.create_from_image(img)
		_cached_textures[cache_key] = new_tex
		atlas_src.texture = new_tex
