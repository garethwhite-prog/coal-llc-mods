extends Node

const MOD_DIR := "gareth-roguelite_directives_mod"

func _ready() -> void:
	var ctrl_script = load("res://mods-unpacked/gareth-roguelite_directives_mod/scripts/roguelite_controller.gd")
	if ctrl_script:
		var ctrl = ctrl_script.new()
		get_tree().root.call_deferred("add_child", ctrl)
	ModLoaderLog.info("Coal LLC 2.0 Roguelite Boardroom Directives & Live Flash Contracts active.", MOD_DIR)
