extends Node

const MOD_DIR := "gareth-tectonic_fracker_mod"

var starter_weapon = null
var all_fracker_items: Array = []

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Tectonic Fracker",        "dmg": 24.0,    "seam": 18,  "price": 150.0 },
	{ "id": "02_copper",      "name": "Copper Tectonic Fracker",        "dmg": 42.0,   "seam": 22,  "price": 470.0 },
	{ "id": "03_iron",        "name": "Iron Tectonic Fracker",          "dmg": 60.0,   "seam": 26,  "price": 670.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Tectonic Fracker",      "dmg": 120.0,   "seam": 32,  "price": 1360.0 },
	{ "id": "05_emerald",     "name": "Emerald Tectonic Fracker",       "dmg": 180.0,   "seam": 38,  "price": 2030.0 },
	{ "id": "06_silver",      "name": "Silver Tectonic Fracker",        "dmg": 600.0,   "seam": 46,  "price": 9430.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Tectonic Fracker",      "dmg": 1800.0,   "seam": 55,  "price": 28300.0 },
	{ "id": "08_gold",        "name": "Gold Tectonic Fracker",          "dmg": 6000.0,  "seam": 65, "price": 94400.0 },
	{ "id": "09_ruby",        "name": "Ruby Tectonic Fracker",          "dmg": 18000.0,  "seam": 76, "price": 283000.0 },
	{ "id": "10_diamond",     "name": "Diamond Tectonic Fracker",       "dmg": 120000.0,  "seam": 88, "price": 2360000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Tectonic Fracker",  "dmg": 300000.0,  "seam": 100, "price": 6700000.0 },
	{ "id": "12_spinel",      "name": "Spinel Tectonic Fracker",        "dmg": 30000000.0,  "seam": 114, "price": 670000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Tectonic Fracker",       "dmg": 3e+11,  "seam": 128, "price": 6.7e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Tectonic Fracker",     "dmg": 3e+16, "seam": 144, "price": 6.7e+17 },
	{ "id": "15_onyx",        "name": "Onyx Tectonic Fracker",          "dmg": 3e+24, "seam": 160, "price": 6.7e+25 }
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
	var equip_script = load("res://mods-unpacked/gareth-tectonic_fracker_mod/scripts/tectonic_fracker_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")

	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "tectonic_fracker_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Industrial seismic harvester.\nFires acoustic fracture pulses that shatter continuous ore seams.\nDamage: %s | Max Seam: %d\nScales with Fracker upgrades." % [_fmt_num(float(t["dmg"])), int(t["seam"])]

		var tex_path := "res://mods-unpacked/gareth-tectonic_fracker_mod/textures/fracker_%s.png" % t["id"]
		item.itemTexture = _load_image_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = t["dmg"]
		equip.seam_limit = t["seam"]
		item.itemEquipEffect = equip

		var buy = buy_script.new()
		item.itemBuyEffect = buy
		var pickup = pickup_script.new()
		item.itemPickupEffect = pickup
		item.pickupSound = pickup_sound

		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["price"] * 0.5
		item.itemUnlocked = true
		item.itemType = "fracker"

		all_fracker_items.append(item)

		if item_unlocks:
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)

	if all_fracker_items.size() > 0:
		starter_weapon = all_fracker_items[0]

	ModLoaderLog.info("15 Tectonic Fracker tiers registered into equipment shop.", MOD_DIR)

func _register_profession() -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-tectonic_fracker_mod/scripts/tectonic_fracker_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Tectonic Fracker"
	p.description = "Industrial seismic harvester.\nFires acoustic fracture pulses that shatter entire continuous ore seams simultaneously.\nScales with bespoke Fracker upgrades."

	var icon_path := "res://mods-unpacked/gareth-tectonic_fracker_mod/textures/tectonic_fracker_icon.png"
	var icon_tex = _load_image_texture(icon_path)
	if icon_tex:
		p.image = icon_tex

	pm.all_professions[109] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("Tectonic Fracker Class (ID 109) registered cleanly.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
