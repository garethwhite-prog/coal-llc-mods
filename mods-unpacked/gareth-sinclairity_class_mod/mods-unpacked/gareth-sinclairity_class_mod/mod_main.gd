extends Node

const MOD_DIR := "gareth-sinclairity_class_mod"

var starter_weapon = null
var all_sinc_items: Array = []

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Optical Emitter",        "dmg": 20.0,    "width": 6.0,  "price": 150.0 },
	{ "id": "02_copper",      "name": "Copper Optical Emitter",        "dmg": 35.0,   "width": 7.0,  "price": 470.0 },
	{ "id": "03_iron",        "name": "Iron Optical Emitter",          "dmg": 50.0,   "width": 8.0,  "price": 670.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Optical Emitter",      "dmg": 100.0,   "width": 9.0,  "price": 1360.0 },
	{ "id": "05_emerald",     "name": "Emerald Optical Emitter",       "dmg": 150.0,   "width": 10.0, "price": 2030.0 },
	{ "id": "06_silver",      "name": "Silver Optical Emitter",        "dmg": 500.0,   "width": 11.0, "price": 9430.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Optical Emitter",      "dmg": 1500.0,   "width": 12.0, "price": 28300.0 },
	{ "id": "08_gold",        "name": "Gold Optical Emitter",          "dmg": 5000.0,  "width": 13.0, "price": 94400.0 },
	{ "id": "09_ruby",        "name": "Ruby Optical Emitter",          "dmg": 15000.0,  "width": 14.0, "price": 283000.0 },
	{ "id": "10_diamond",     "name": "Diamond Optical Emitter",       "dmg": 100000.0,  "width": 15.0, "price": 2360000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Optical Emitter",  "dmg": 250000.0,  "width": 16.0, "price": 6700000.0 },
	{ "id": "12_spinel",      "name": "Spinel Optical Emitter",        "dmg": 25000000.0,  "width": 17.0, "price": 670000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Optical Emitter",       "dmg": 2.5e+11,  "width": 18.0, "price": 6.7e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Optical Emitter",     "dmg": 2.5e+16, "width": 20.0, "price": 6.7e+17 },
	{ "id": "15_onyx",        "name": "Onyx Optical Emitter",          "dmg": 2.5e+24, "width": 22.0, "price": 6.7e+25 }
]

func _load_image_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var buf: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if buf.size() > 0:
			var img := Image.new()
			if img.load_png_from_buffer(buf) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _ready() -> void:
	_register_weapon_tiers()
	_register_profession()

func _register_weapon_tiers() -> void:
	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://resources/BuyEffects/Scripts/AddToInventory.gd")
	var pickup_script = load("res://resources/PickupEffects/Scripts/PickupToInventory.gd")
	var equip_script = load("res://mods-unpacked/gareth-sinclairity_class_mod/scripts/sinclairity_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")

	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "sinclairity_prism_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Continuous spectral prism miner.\nMelts rock layers with high-energy refracted light.\nDamage: %s/s | Beam Width: %.0fpx" % [_fmt_num(float(t["dmg"])), float(t["width"])]

		var tex_path := "res://mods-unpacked/gareth-sinclairity_class_mod/textures/prism_%s.png" % t["id"]
		item.itemTexture = _load_image_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = t["dmg"]
		equip.beam_width = t["width"]
		item.itemEquipEffect = equip

		var buy = buy_script.new()
		item.itemBuyEffect = buy
		var pickup = pickup_script.new()
		item.itemPickupEffect = pickup
		item.pickupSound = pickup_sound

		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["price"] * 0.5
		item.itemUnlocked = true
		item.itemType = "sinclair_prism"

		all_sinc_items.append(item)

		if item_unlocks:
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)

	if all_sinc_items.size() > 0:
		starter_weapon = all_sinc_items[0]

	ModLoaderLog.info("15 Rainbow Sinclairity Optical Emitter tiers registered into equipment shop.", MOD_DIR)

func _register_profession() -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-sinclairity_class_mod/scripts/sinclairity_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Rainbow Sinclairity"
	p.description = "Experimental spectral optics miner.\nMelts stone with a continuous prismatic energy beam.\nStarts with the Shoddy Optical Emitter."

	var icon_path := "res://mods-unpacked/gareth-sinclairity_class_mod/textures/sinclairity_icon.png"
	var icon_tex = _load_image_texture(icon_path)
	if icon_tex:
		p.image = icon_tex

	pm.all_professions[104] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("Rainbow Sinclairity Class (ID 104) registered cleanly.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
