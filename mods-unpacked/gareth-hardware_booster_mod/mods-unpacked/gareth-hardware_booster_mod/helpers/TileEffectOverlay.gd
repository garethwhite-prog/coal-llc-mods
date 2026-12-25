class_name TileEffectOverlay
extends Node2D

const WET_TEX := preload("res://assets/Tilemaps/wet_tile.png")
const POISON_TEX := preload("res://assets/Tilemaps/poison_tile.png")
const FIRE_TEX := preload("res://assets/Tilemaps/on_fire_tile.png")

var chunk: TileMapChunk = null
var _dirty: bool = false

func mark_dirty() -> void:
	if not _dirty:
		_dirty = true
		queue_redraw()

func _draw() -> void:
	_dirty = false
	if not is_instance_valid(chunk):
		return
	if chunk.state == TileMapChunk.States.DISABLED:
		return

	var half := Vector2(8.0, 8.0)
	if not chunk.wet_tiles.is_empty():
		for idx in chunk.wet_tiles.keys():
			if chunk.wet_tiles[idx] == null:
				var p: Vector2 = chunk.map_to_local(chunk.array_to_pos(idx)) - half
				draw_texture(WET_TEX, p)

	if not chunk.poison_tiles.is_empty():
		for idx in chunk.poison_tiles.keys():
			var entry: Dictionary = chunk.poison_tiles[idx]
			if entry.get("sprite", null) == null:
				var p: Vector2 = chunk.map_to_local(chunk.array_to_pos(idx)) - half
				draw_texture(POISON_TEX, p)

	if not chunk.burn_tiles.is_empty():
		for idx in chunk.burn_tiles.keys():
			var entry: Dictionary = chunk.burn_tiles[idx]
			if entry.get("sprite", null) == null:
				var p: Vector2 = chunk.map_to_local(chunk.array_to_pos(idx)) - half
				draw_texture(FIRE_TEX, p)
