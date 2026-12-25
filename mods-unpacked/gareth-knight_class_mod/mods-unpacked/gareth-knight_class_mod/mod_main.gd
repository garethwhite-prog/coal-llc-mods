extends Node

const MOD_DIR := "gareth-knight_class_mod"

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Knight Sword",        "dmg": 25.0,      "price": 0.0,                    "sell": 0.0 },
	{ "id": "02_copper",      "name": "Copper Knight Sword",        "dmg": 43.8,     "price": 470.0,                 "sell": 235.0 },
	{ "id": "03_iron",        "name": "Iron Knight Sword",          "dmg": 62.5,     "price": 670.0,                 "sell": 335.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Knight Sword",      "dmg": 125.0,     "price": 1360.0,                "sell": 680.0 },
	{ "id": "05_emerald",     "name": "Emerald Knight Sword",       "dmg": 187.5,    "price": 2030.0,                "sell": 1015.0 },
	{ "id": "06_silver",      "name": "Silver Knight Sword",        "dmg": 625.0,    "price": 9430.0,               "sell": 4715.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Knight Sword",      "dmg": 1875.0,    "price": 28300.0,               "sell": 14150.0 },
	{ "id": "08_gold",        "name": "Gold Knight Sword",          "dmg": 6250.0,    "price": 94400.0,              "sell": 47200.0 },
	{ "id": "09_ruby",        "name": "Ruby Knight Sword",          "dmg": 18750.0,   "price": 283000.0,              "sell": 141500.0 },
	{ "id": "10_diamond",     "name": "Diamond Knight Sword",       "dmg": 125000.0,   "price": 2360000.0,             "sell": 1180000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Knight Sword",  "dmg": 312500.0,   "price": 6700000.0,             "sell": 3350000.0 },
	{ "id": "12_spinel",      "name": "Spinel Knight Sword",        "dmg": 31250000.0,  "price": 670000000.0,            "sell": 335000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Knight Sword",       "dmg": 3.125e+11,  "price": 6.7e+12,        "sell": 3.35e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Knight Sword",     "dmg": 3.125e+16,  "price": 6.7e+17,   "sell": 3.35e+17 },
	{ "id": "15_onyx",        "name": "Onyx Knight Sword",          "dmg": 3.125e+24, "price": 6.7e+25, "sell": 3.35e+25 }
]

func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	if FileAccess.file_exists(path):
		var buffer = FileAccess.get_file_as_bytes(path)
		if buffer.size() > 0:
			var img = Image.new()
			if img.load_png_from_buffer(buffer) == OK:
				return ImageTexture.create_from_image(img)
	return null

var starter_weapon = null

func _ready() -> void:
	if ResourceLoader.exists("res://mods-unpacked/gareth-mod_manager_mod/scripts/mod_registry.gd"):
		var reg = load("res://mods-unpacked/gareth-mod_manager_mod/scripts/mod_registry.gd")
		if reg and not reg.is_mod_active_for_run("knight_class"):
			return

	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://resources/BuyEffects/Scripts/AddToInventory.gd")
	var pickup_script = load("res://resources/PickupEffects/Scripts/PickupToInventory.gd")
	var equip_script = load("res://mods-unpacked/gareth-knight_class_mod/scripts/knight_sword_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "KnightSword_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Broadsword (%s damage). Sweeps in a wide 180° frontal arc cleaving rock and ore." % _fmt_num(float(t["dmg"]))
		item.itemType = "sword"
		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["sell"]
		item.itemUnlocked = true
		item.pickupSound = pickup_sound

		var res_path := "res://mods-unpacked/gareth-knight_class_mod/items/KnightSword_%s.tres" % t["id"]
		item.resource_path = res_path
		item.take_over_path(res_path)

		var tex_name = t["name"].replace(" Knight Sword", "").replace(" ", "")
		var tex_path = "res://assets/Equipment/Sword-%s.png" % tex_name
		if not ResourceLoader.exists(tex_path):
			tex_path = "res://mods-unpacked/gareth-knight_class_mod/textures/Sword-%s.png" % tex_name
		item.itemTexture = _load_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = float(t["dmg"])
		item.itemEquipEffect = equip
		item.itemBuyEffect = buy_script.new()
		item.itemPickupEffect = pickup_script.new()

		if t["id"] == "01_shoddy":
			starter_weapon = item

		if item_unlocks:
			var already_registered := false
			for existing in item_unlocks.all_equipment_items:
				if existing and existing.itemID == item.itemID:
					already_registered = true
					break
			if not already_registered:
				item_unlocks.all_equipment_items.append(item)

	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return

	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-knight_class_mod/scripts/knight_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Knight"
	p.description = "Master of chivalric blade combat.\nStarts with a Shoddy Sword.\nAll 15 sword tiers, standalone weapons, and tools are purchasable."
	p.image = _load_texture("res://assets/Equipment/Sword-Shoddy.png")

	pm.all_professions[101] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("15 Knight Sword tiers registered programmatically into shop.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
