extends Object

const UI_HELPER := preload("res://mods-unpacked/gareth-controller_support_mod/helpers/ControllerSettingsUI.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	UI_HELPER.build_controller_tab(chain.reference_object)
