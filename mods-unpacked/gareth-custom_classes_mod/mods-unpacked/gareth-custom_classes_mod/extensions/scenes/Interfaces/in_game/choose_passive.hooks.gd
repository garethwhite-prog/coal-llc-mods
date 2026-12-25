extends Object

const HELPER := preload("res://mods-unpacked/gareth-custom_classes_mod/scripts/custom_classes_helper.gd")

func set_up_buttons(chain: ModLoaderHookChain) -> void:
	var screen = chain.reference_object
	if not is_instance_valid(screen):
		chain.execute_next([])
		return
	if HELPER.has_custom_choice(screen):
		HELPER.apply_button_labels(screen)
		return
	chain.execute_next([])

func _on_button_pressed(chain: ModLoaderHookChain) -> void:
	HELPER.handle_button_click(chain, 0)

func _on_button_2_pressed(chain: ModLoaderHookChain) -> void:
	HELPER.handle_button_click(chain, 1)

func _on_button_3_pressed(chain: ModLoaderHookChain) -> void:
	HELPER.handle_button_click(chain, 2)
