extends Node

const ENGINE := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/PerformanceEngine.gd")

func _physics_process(_delta: float) -> void:
	ENGINE.process_mega_bombs()
