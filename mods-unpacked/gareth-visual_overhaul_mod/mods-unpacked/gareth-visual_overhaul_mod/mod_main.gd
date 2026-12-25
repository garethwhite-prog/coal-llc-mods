extends Node

const MOD_ID := "gareth-visual_overhaul_mod"
const CONTROLLER_SCRIPT := preload("res://mods-unpacked/gareth-visual_overhaul_mod/scripts/visual_overhaul_controller.gd")

func _init() -> void:
	ModLoaderLog.info("Initializing Coal LLC Remastered HD Graphics & GPU Overhaul v4.1.1...", MOD_ID)
	ModLoaderMod.install_script_hooks(
		"res://scenes/Interfaces/Menus/settings_2.gd",
		"res://mods-unpacked/gareth-visual_overhaul_mod/extensions/scenes/Interfaces/Menus/settings_2.hooks.gd"
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/ItemPickup2.gd",
		"res://mods-unpacked/gareth-visual_overhaul_mod/extensions/scripts/ItemPickup2.hooks.gd"
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/FlyingCoal.gd",
		"res://mods-unpacked/gareth-visual_overhaul_mod/extensions/scripts/FlyingCoal.hooks.gd"
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/Pickaxe.gd",
		"res://mods-unpacked/gareth-visual_overhaul_mod/extensions/scripts/Pickaxe.hooks.gd"
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/StateMachine/Player2/player_2.gd",
		"res://mods-unpacked/gareth-visual_overhaul_mod/extensions/scripts/StateMachine/Player2/player_2.hooks.gd"
	)

func _ready() -> void:
	call_deferred("_spawn_controller")

func _spawn_controller() -> void:
	var root: Node = get_tree().root
	if not root:
		return
	if root.has_node("VisualOverhaulController"):
		return
	var ctrl: Node = CONTROLLER_SCRIPT.new()
	ctrl.name = "VisualOverhaulController"
	root.add_child(ctrl)
	ModLoaderLog.info("GPU Visual Overhaul Controller active on Vulkan Forward+ pipeline.", MOD_ID)
