extends Node

const MOD_DIR := "gareth-collector_priority_mod"

func _init() -> void:
	var ext_dir: String = ModLoaderMod.get_unpacked_dir().path_join(MOD_DIR).path_join("extensions")
	ModLoaderMod.install_script_hooks(
		"res://scripts/loot_drops.gd",
		ext_dir.path_join("scripts/loot_drops.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scripts/LootCollectorUFO.gd",
		ext_dir.path_join("scripts/LootCollectorUFO.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/Interfaces/Menus/settings_2.gd",
		ext_dir.path_join("scenes/Interfaces/Menus/settings_2.hooks.gd")
	)
	ModLoaderLog.info("Collector Priority System v2.0.0 active (Random, Specific Mineral, Tabatha Auto-Quest).", MOD_DIR)
