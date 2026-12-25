extends Object

const HELPER := preload("res://mods-unpacked/gareth-martial_legends_mod/scripts/martial_legends_helper.gd")

func attack_tile(chain: ModLoaderHookChain, count: float) -> void:
	chain.execute_next([count])
	HELPER.handle_boxing_attack(chain.reference_object, count)
