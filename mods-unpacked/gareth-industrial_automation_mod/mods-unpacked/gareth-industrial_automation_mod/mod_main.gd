extends Node

const MOD_DIR := "gareth-industrial_automation_mod"

const RIG_DEFS: Array[Dictionary] = [
	{
		"id": "ind_conveyor",
		"kind": "conveyor",
		"name": "Mag-Lev Conveyor Belt",
		"price": 450.0,
		"tex": "ind_conveyor.png",
		"desc": "Redeployable 10-tile motorized Mag-Lev Conveyor! Auto-aims toward nearby Blast Furnaces/Pylons, propels ore & boosts miner sprint +65%. [LMB Place | RMB Flip]"
	},
	{
		"id": "ind_furnace",
		"kind": "furnace",
		"name": "Subterranean Blast Furnace",
		"price": 3500.0,
		"tex": "ind_furnace.png",
		"desc": "Redeployable Dwarven-Steampunk Smelter Forge! Pulls nearby & conveyor-fed ore, smelting it into Refined Ingots for 2.25x Cash while crediting 100% of Coal straight to your Quota!"
	},
	{
		"id": "ind_thumper",
		"kind": "thumper",
		"name": "Seismic Thumper Rig",
		"price": 14000.0,
		"tex": "ind_thumper.png",
		"desc": "Redeployable automated tungsten pile-driver! Pounds a 4.5-tile rock radius every 1.1s (scales dynamically with your Pickaxe & Day tier) straight onto your Conveyors & Furnaces!"
	},
	{
		"id": "ind_pylon",
		"kind": "pylon",
		"name": "Quantum Deposit Pylon",
		"price": 65000.0,
		"tex": "ind_pylon.png",
		"desc": "Redeployable deep-mine Quantum Teleportation Relay! Vacuums & teleports nearby ore straight to the Surface Stockpile at 100% survival + 35% Quantum Purity cash bonus!"
	}
]

func _load_png(filename: String) -> Texture2D:
	var path: String = "res://mods-unpacked/gareth-industrial_automation_mod/textures/" + filename
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Texture2D:
			return r
	if FileAccess.file_exists(path):
		var buf: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if buf.size() > 16:
			var img := Image.new()
			if img.load_png_from_buffer(buf) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	_register_industrial_rigs()
	var ctrl_script = load("res://mods-unpacked/gareth-industrial_automation_mod/scripts/industrial_controller.gd")
	if ctrl_script:
		var ctrl = ctrl_script.new()
		get_tree().root.call_deferred("add_child", ctrl)
	ModLoaderLog.info("Coal LLC 2.0 Industrial Automation (Conveyors, Blast Furnaces, Seismic Thumpers, Quantum Pylons) initialized.", MOD_DIR)

func _register_industrial_rigs() -> void:
	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://resources/BuyEffects/Scripts/AddToInventory.gd")
	var pickup_script = load("res://resources/PickupEffects/Scripts/PickupToInventory.gd")
	var equip_script = load("res://mods-unpacked/gareth-industrial_automation_mod/scripts/industrial_rig_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/pickup.wav") if ResourceLoader.exists("res://assets/sound/sound effects/pickup.wav") else load("res://assets/sound/sound effects/SwordThud.wav")
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")
	if not item_script or not item_unlocks:
		return

	for rd in RIG_DEFS:
		var already := false
		for existing in item_unlocks.all_equipment_items:
			if existing and existing.itemID == rd["id"]:
				already = true
				break
		if already:
			continue

		var tex: Texture2D = _load_png(str(rd["tex"]))
		var item = item_script.new()
		item.itemID = str(rd["id"])
		item.itemName = str(rd["name"])
		item.itemDescription = str(rd["desc"])
		item.itemTexture = tex
		item.itemBuyPrice = float(rd["price"])
		item.itemSellPrice = float(rd["price"]) * 0.5
		item.itemUnlocked = true
		item.itemType = "industrial_rig"
		item.pickupSound = pickup_sound
		item.itemBuyEffect = buy_script.new()
		item.itemPickupEffect = pickup_script.new()

		var eq = equip_script.new()
		eq.rig_kind = str(rd["kind"])
		eq.rig_texture = tex
		item.itemEquipEffect = eq

		var virtual_path: String = "res://mods-unpacked/gareth-industrial_automation_mod/" + str(rd["id"]) + ".tres"
		item.resource_path = virtual_path
		item.take_over_path(virtual_path)
		item_unlocks.all_equipment_items.append(item)
