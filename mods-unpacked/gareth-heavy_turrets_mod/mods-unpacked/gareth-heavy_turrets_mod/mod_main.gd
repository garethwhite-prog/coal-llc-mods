extends Node

const MOD_ID := "gareth-heavy_turrets_mod"
const ICON_PATH := "res://mods-unpacked/gareth-heavy_turrets_mod/assets/turret_icon.png"

func _load_png(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var buf := FileAccess.get_file_as_bytes(path)
		if buf.size() > 0:
			var img := Image.new()
			if img.load_png_from_buffer(buf) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")
	if item_unlocks:
		var item = load("res://mods-unpacked/gareth-heavy_turrets_mod/items/HeavyTurretItem.tres")
		if item:
			var hd_icon := _load_png(ICON_PATH)
			if hd_icon != null:
				item.itemTexture = hd_icon
			item.itemDescription = "Deployable armored twin-barrel mining turret.\nAutomatically tracks and fires high-impact kinetic rounds at ore veins within 14 tiles (scales with Pickaxe & Miner Damage)."
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)
			if not (item in item_unlocks.all_items):
				item_unlocks.all_items.append(item)
	ModLoaderLog.info("Heavy Automated Turrets v2.0.0 active with HD armored sprites and tracer VFX.", MOD_ID)
