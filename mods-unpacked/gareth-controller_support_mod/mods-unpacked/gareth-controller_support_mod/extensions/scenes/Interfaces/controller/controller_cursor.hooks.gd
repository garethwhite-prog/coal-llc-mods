extends Object

const CFG := preload("res://mods-unpacked/gareth-controller_support_mod/helpers/ControllerConfig.gd")

func move_controller_pointer(chain: ModLoaderHookChain) -> void:
	CFG.ensure_loaded()
	if CFG.enabled:
		# Handled cleanly in viewport coordinates by ControllerSupportManager (prevents vanilla world-vs-screen teleport bug)
		return
	chain.execute_next([])
