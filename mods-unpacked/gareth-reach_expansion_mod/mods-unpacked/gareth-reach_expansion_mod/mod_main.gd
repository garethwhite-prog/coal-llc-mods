extends Node

const MOD_ID := "gareth-reach_expansion_mod"

func _init() -> void:
	var unpacked_dir: String = ModLoaderMod.get_unpacked_dir().path_join(MOD_ID)
	var ext_dir: String = unpacked_dir.path_join("extensions")

	ModLoaderMod.install_script_hooks(
		"res://scripts/Stockpile.gd",
		ext_dir.path_join("scripts/Stockpile.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/NPCs/quest_scene_manager.gd",
		ext_dir.path_join("scenes/NPCs/quest_scene_manager.hooks.gd")
	)
	ModLoaderMod.install_script_hooks(
		"res://scenes/Stages/management_screen.gd",
		ext_dir.path_join("scenes/Stages/management_screen.hooks.gd")
	)
	ModLoaderLog.info("Expanded Interaction Reach v1.1.0 online!", MOD_ID)

func _ready() -> void:
	_register_bonus_shop_item()

func _register_bonus_shop_item() -> void:
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")
	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://mods-unpacked/gareth-reach_expansion_mod/scripts/buy_reach_expansion.gd")
	if not item_unlocks or not item_script or not buy_script:
		return
	for existing in item_unlocks.all_bonus_items:
		if existing and existing.itemID == "reach_expansion_perk":
			return
	var item = item_script.new()
	item.itemID = "reach_expansion_perk"
	item.itemName = "Reach Expansion (+1 Tile)"
	item.itemDescription = "Expands stockpile deposit and NPC interaction reach by +1 tile (+24px). Rare non-scaling utility perk."
	item.itemBuyPrice = 15000.0
	item.itemSellPrice = 0.0
	item.itemUnlocked = true
	item.itemType = "bonus"
	item.itemBuyEffect = buy_script.new()
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var gold := Color(1.0, 0.85, 0.25, 1.0)
	var cyan := Color(0.30, 0.90, 1.0, 1.0)
	for x in range(16):
		for y in range(16):
			var d: float = Vector2(float(x) - 7.5, float(y) - 7.5).length()
			if d >= 5.5 and d <= 7.2:
				img.set_pixel(x, y, cyan)
			elif d <= 2.6:
				img.set_pixel(x, y, gold)
	item.itemTexture = ImageTexture.create_from_image(img)
	item_unlocks.all_bonus_items.append(item)
	if not (item in item_unlocks.all_items):
		item_unlocks.all_items.append(item)
