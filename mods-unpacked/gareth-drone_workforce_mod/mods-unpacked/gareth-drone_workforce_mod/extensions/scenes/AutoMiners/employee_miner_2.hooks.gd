extends Object

const FACTORY := preload("res://mods-unpacked/gareth-drone_workforce_mod/scripts/drone_texture_factory.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var miner = chain.reference_object
	if not is_instance_valid(miner):
		return

	var sprites_node = miner.get_node_or_null("Sprites")
	if is_instance_valid(sprites_node) and sprites_node is CanvasItem:
		sprites_node.visible = false

	var drone_spr = miner.get_node_or_null("MinerDroneSprite")
	if not drone_spr:
		drone_spr = Sprite2D.new()
		drone_spr.name = "MinerDroneSprite"
		var tex: Texture2D = FACTORY.create_miner_drone_texture()
		drone_spr.texture = tex
		drone_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if tex and tex.get_width() > 64:
			var sc: float = 34.0 / float(tex.get_width())
			drone_spr.scale = Vector2(sc, sc)
		else:
			drone_spr.scale = Vector2(1.5, 1.5)
		drone_spr.position = Vector2(0.0, -6.0)
		drone_spr.z_index = 2
		miner.call_deferred("add_child", drone_spr)
