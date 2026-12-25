extends Object

const ICON_REMASTER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualIconRemaster.gd")

func on_EquippedItem(chain: ModLoaderHookChain, item) -> void:
	chain.execute_next([item])
	ICON_REMASTER.normalize_pickaxe_pointer(chain.reference_object)
