extends Object

const ICON_REMASTER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualIconRemaster.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	ICON_REMASTER.normalize_player_equipped_sprite(chain.reference_object)

func on_itemEquipped(chain: ModLoaderHookChain, item: Item) -> void:
	chain.execute_next([item])
	ICON_REMASTER.normalize_player_equipped_sprite(chain.reference_object)
