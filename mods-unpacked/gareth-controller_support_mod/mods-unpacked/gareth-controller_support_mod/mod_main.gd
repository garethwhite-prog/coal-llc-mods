extends Node

const MOD_ID := "gareth-controller_support_mod"
const MANAGER_SCRIPT := preload("res://mods-unpacked/gareth-controller_support_mod/scripts/controller_support_manager.gd")

func _init() -> void:
	ModLoaderMod.install_script_hooks(
		"res://scenes/Interfaces/Menus/settings_2.gd",
		"res://mods-unpacked/gareth-controller_support_mod/extensions/scenes/Interfaces/Menus/settings_2.hooks.gd"
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/Interfaces/controller/controller_cursor.gd",
		"res://mods-unpacked/gareth-controller_support_mod/extensions/scenes/Interfaces/controller/controller_cursor.hooks.gd"
	)
	ModLoaderLog.info("Full Twin-Stick Controller & Steam Deck Support v1.0.0 hooks installed.", MOD_ID)

func _ready() -> void:
	call_deferred("_spawn_manager")

func _spawn_manager() -> void:
	var root: Node = get_tree().root
	if not root or root.has_node("ControllerSupportManager"):
		return
	var mgr: Node = MANAGER_SCRIPT.new()
	mgr.name = "ControllerSupportManager"
	root.add_child(mgr)
	ModLoaderLog.info("Controller & Steam Deck Support Manager active.", MOD_ID)
