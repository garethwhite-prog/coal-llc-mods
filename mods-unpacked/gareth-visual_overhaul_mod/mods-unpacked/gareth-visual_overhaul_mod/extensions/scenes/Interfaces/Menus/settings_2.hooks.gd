extends Object

const UI_HELPER := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualSettingsUI.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	UI_HELPER.build_graphics_tab(chain.reference_object)
