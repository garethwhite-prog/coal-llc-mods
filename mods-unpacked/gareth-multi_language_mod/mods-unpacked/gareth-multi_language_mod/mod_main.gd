extends Node

const MOD_ID := "gareth-multi_language_mod"
const CONTROLLER_SCRIPT := preload("res://mods-unpacked/gareth-multi_language_mod/scripts/multi_language_controller.gd")

func _init() -> void:
	ModLoaderMod.install_script_hooks(
		"res://scenes/Interfaces/Menus/settings_2.gd",
		"res://mods-unpacked/gareth-multi_language_mod/extensions/scenes/Interfaces/Menus/settings_2.hooks.gd"
	)
	ModLoaderLog.info("Coal LLC Universal Language Pack v1.0.0 (28 Languages) hooks installed.", MOD_ID)

func _ready() -> void:
	call_deferred("_spawn_controller")

func _spawn_controller() -> void:
	var root: Node = get_tree().root
	if not root or root.has_node("MultiLanguageController"):
		return
	var ctrl: Node = CONTROLLER_SCRIPT.new()
	ctrl.name = "MultiLanguageController"
	root.add_child(ctrl)
	ModLoaderLog.info("Universal Multi-Language Controller active (28 built-in languages + community JSON overrides).", MOD_ID)
