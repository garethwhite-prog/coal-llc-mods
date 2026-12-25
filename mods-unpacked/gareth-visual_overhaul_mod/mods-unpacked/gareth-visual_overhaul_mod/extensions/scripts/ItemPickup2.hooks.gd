extends Object

const ICON_REMASTER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualIconRemaster.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	ICON_REMASTER.normalize_pickup_sprites(chain.reference_object)
