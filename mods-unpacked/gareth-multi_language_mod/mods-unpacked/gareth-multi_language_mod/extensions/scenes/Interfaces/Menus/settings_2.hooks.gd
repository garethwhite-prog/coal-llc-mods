extends Object

const UI_HELPER := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/LanguageSettingsUI.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	UI_HELPER.build_language_tab(chain.reference_object)
