extends Texture2D

const SELF_PATH: String = "res://mods-unpacked/gareth-visual_overhaul_mod/helpers/HDScaledTexture2D.gd"

var source_texture: Texture2D = null
var logical_width: int = 16
var logical_height: int = 16

static func wrap(tex: Texture2D, target_px: int = 16) -> Texture2D:
	if tex == null:
		return null
	if "source_texture" in tex:
		return tex
	var w: int = tex.get_width()
	var h: int = tex.get_height()
	if w <= target_px and h <= target_px:
		return tex
	var self_script: Script = load(SELF_PATH) as Script
	if self_script == null:
		return tex
	var wrapper = self_script.new()
	wrapper.source_texture = tex
	if w >= h and w > 0:
		wrapper.logical_width = target_px
		wrapper.logical_height = maxi(1, int(round(float(h) * float(target_px) / float(w))))
	elif h > 0:
		wrapper.logical_height = target_px
		wrapper.logical_width = maxi(1, int(round(float(w) * float(target_px) / float(h))))
	else:
		wrapper.logical_width = target_px
		wrapper.logical_height = target_px
	return wrapper

static func unwrap(tex: Texture2D) -> Texture2D:
	if tex != null and ("source_texture" in tex) and tex.source_texture != null:
		return tex.source_texture
	return tex

func _get_width() -> int:
	return logical_width

func _get_height() -> int:
	return logical_height

func _has_alpha() -> bool:
	return source_texture.has_alpha() if source_texture != null else true

func _is_pixel_opaque(_x: int, _y: int) -> bool:
	return true

func _draw(to_canvas_item: RID, pos: Vector2, modulate: Color, transpose: bool) -> void:
	if source_texture != null:
		source_texture.draw_rect(to_canvas_item, Rect2(pos, Vector2(float(logical_width), float(logical_height))), false, modulate, transpose)

func _draw_rect(to_canvas_item: RID, rect: Rect2, tile: bool, modulate: Color, transpose: bool) -> void:
	if source_texture != null:
		source_texture.draw_rect(to_canvas_item, rect, tile, modulate, transpose)

func _draw_rect_region(to_canvas_item: RID, rect: Rect2, src_rect: Rect2, modulate: Color, transpose: bool, clip_uv: bool) -> void:
	if source_texture == null:
		return
	var sw: float = float(maxi(1, source_texture.get_width()))
	var sh: float = float(maxi(1, source_texture.get_height()))
	var sx: float = sw / float(maxi(1, logical_width))
	var sy: float = sh / float(maxi(1, logical_height))
	var mapped_src: Rect2
	if src_rect.size.x <= 0.0 or src_rect.size.y <= 0.0:
		mapped_src = Rect2(0.0, 0.0, sw, sh)
	else:
		mapped_src = Rect2(src_rect.position.x * sx, src_rect.position.y * sy, src_rect.size.x * sx, src_rect.size.y * sy)
	source_texture.draw_rect_region(to_canvas_item, rect, mapped_src, modulate, transpose, clip_uv)
