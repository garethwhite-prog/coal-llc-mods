extends Node

const MOD_DIR := "gareth-water_spirit_mod"

const TIER_DATA := [
	{ "tier": 1,  "id": "01_shoddy",      "label": "Shoddy",       "radius": 28.0,  "speed": 7.5,  "brush": 1, "dmg": 35.0,                     "price": 0.0 },
	{ "tier": 2,  "id": "02_copper",      "label": "Copper",       "radius": 36.0,  "speed": 8.5,  "brush": 1, "dmg": 180.0,                    "price": 5000.0 },
	{ "tier": 3,  "id": "03_iron",        "label": "Iron",         "radius": 44.0,  "speed": 9.5,  "brush": 1, "dmg": 900.0,                    "price": 18000.0 },
	{ "tier": 4,  "id": "04_sapphire",    "label": "Sapphire",     "radius": 52.0,  "speed": 10.5, "brush": 1, "dmg": 4500.0,                   "price": 50000.0 },
	{ "tier": 5,  "id": "05_emerald",     "label": "Emerald",      "radius": 60.0,  "speed": 11.5, "brush": 1, "dmg": 22000.0,                  "price": 150000.0 },
	{ "tier": 6,  "id": "06_silver",      "label": "Silver",       "radius": 72.0,  "speed": 12.5, "brush": 2, "dmg": 120000.0,                 "price": 450000.0 },
	{ "tier": 7,  "id": "07_amethyst",    "label": "Amethyst",     "radius": 84.0,  "speed": 13.5, "brush": 2, "dmg": 650000.0,                 "price": 1200000.0 },
	{ "tier": 8,  "id": "08_gold",        "label": "Gold",         "radius": 96.0,  "speed": 14.5, "brush": 2, "dmg": 3500000.0,                "price": 3500000.0 },
	{ "tier": 9,  "id": "09_ruby",        "label": "Ruby",         "radius": 110.0, "speed": 15.5, "brush": 2, "dmg": 20000000.0,               "price": 10000000.0 },
	{ "tier": 10, "id": "10_diamond",     "label": "Diamond",      "radius": 125.0, "speed": 16.5, "brush": 3, "dmg": 150000000.0,              "price": 30000000.0 },
	{ "tier": 11, "id": "11_pinkdiamond", "label": "Pink Diamond", "radius": 140.0, "speed": 17.5, "brush": 3, "dmg": 1500000000.0,             "price": 90000000.0 },
	{ "tier": 12, "id": "12_spinel",      "label": "Spinel",       "radius": 160.0, "speed": 18.5, "brush": 3, "dmg": 25000000000.0,            "price": 1200000000.0 },
	{ "tier": 13, "id": "13_uranium",     "label": "Uranium",      "radius": 180.0, "speed": 19.5, "brush": 4, "dmg": 500000000000.0,           "price": 12000000000000.0 },
	{ "tier": 14, "id": "14_moonstone",   "label": "Moonstone",    "radius": 200.0, "speed": 21.0, "brush": 4, "dmg": 15000000000000.0,         "price": 1200000000000000000.0 },
	{ "tier": 15, "id": "15_onyx",        "label": "Onyx",         "radius": 220.0, "speed": 23.0, "brush": 5, "dmg": 500000000000000.0,        "price": 500000000000000000000000.0 }
]

const ELEMENT_DEFS := [
	{
		"element": "water",
		"id_prefix": "water_spirit_",
		"tex_prefix": "spirit_",
		"title": "Water Spirit",
		"item_type": "water_spirit",
		"desc": "Luminous aquatic fairy companion.\nOrbits player (radius: %.0fpx) and saturates surrounding rock strata with Wet.\nStacks simultaneously with Fire & Poison Spirits! Toggle with Left-Click."
	},
	{
		"element": "fire",
		"id_prefix": "fire_spirit_",
		"tex_prefix": "fire_spirit_",
		"title": "Fire Spirit",
		"item_type": "fire_spirit",
		"desc": "Blazing phoenix ember companion.\nOrbits player (radius: %.0fpx) and ignites surrounding rock strata with Burning damage (scales with Pickaxe & Fire Damage).\nStacks simultaneously with Water & Poison Spirits! Toggle with Left-Click."
	},
	{
		"element": "poison",
		"id_prefix": "poison_spirit_",
		"tex_prefix": "poison_spirit_",
		"title": "Poison Spirit",
		"item_type": "poison_spirit",
		"desc": "Caustic emerald spore companion.\nOrbits player (radius: %.0fpx) and corrodes surrounding rock strata with Poison damage (scales with Pickaxe & Poison Damage).\nStacks simultaneously with Water & Fire Spirits! Toggle with Left-Click."
	}
]

func _load_image_texture(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var buffer = FileAccess.get_file_as_bytes(path)
		if buffer.size() > 0:
			var img = Image.new()
			if img.load_png_from_buffer(buffer) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://resources/BuyEffects/Scripts/AddToInventory.gd")
	var pickup_script = load("res://resources/PickupEffects/Scripts/PickupToInventory.gd")
	var equip_script = load("res://mods-unpacked/gareth-water_spirit_mod/scripts/water_spirit_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/pickup.wav")
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	if not item_unlocks:
		return

	var registered_count: int = 0
	for ed in ELEMENT_DEFS:
		var elem: String = ed["element"]
		for t in TIER_DATA:
			var item = item_script.new()
			item.itemID = ed["id_prefix"] + t["id"]
			item.itemName = "%s %s" % [t["label"], ed["title"]]
			item.itemDescription = ed["desc"] % float(t["radius"])
			item.itemType = ed["item_type"]
			item.itemBuyPrice = t["price"]
			item.itemSellPrice = t["price"] * 0.5
			item.itemUnlocked = true
			item.pickupSound = pickup_sound

			var res_path := "res://mods-unpacked/gareth-water_spirit_mod/items/%s%s.tres" % [ed["id_prefix"], t["id"]]
			item.resource_path = res_path
			item.take_over_path(res_path)

			var tex_path := "res://mods-unpacked/gareth-water_spirit_mod/textures/%s%s.png" % [ed["tex_prefix"], t["id"]]
			item.itemTexture = _load_image_texture(tex_path)

			var equip = equip_script.new()
			equip.element_type = elem
			equip.orbit_radius = t["radius"]
			equip.rotation_speed = t["speed"]
			equip.brush_radius = t["brush"]
			equip.base_damage = t["dmg"]
			equip.tier_index = t["tier"]
			item.itemEquipEffect = equip

			item.itemBuyEffect = buy_script.new()
			item.itemPickupEffect = pickup_script.new()

			var already_registered := false
			for existing in item_unlocks.all_equipment_items:
				if existing and existing.itemID == item.itemID:
					already_registered = true
					break
			if not already_registered:
				item_unlocks.all_equipment_items.append(item)
				registered_count += 1

	ModLoaderLog.info("Elemental Spirits v2.0.0 ready: %d companions registered (15 Water + 15 Fire + 15 Poison)." % registered_count, MOD_DIR)
