extends Node

const MOD_DIR := "gareth-debt_executioner_mod"

var starter_weapon = null
var all_debt_items: Array = []

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Enforcer Minigun",        "dmg": 14.0,   "rate": 0.09,  "price": 150.0 },
	{ "id": "02_copper",      "name": "Copper Enforcer Minigun",        "dmg": 24.5,   "rate": 0.085, "price": 658.0 },
	{ "id": "03_iron",        "name": "Iron Enforcer Minigun",          "dmg": 35.0,   "rate": 0.08,  "price": 938.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Enforcer Minigun",      "dmg": 70.0,   "rate": 0.075, "price": 1904.0 },
	{ "id": "05_emerald",     "name": "Emerald Enforcer Minigun",       "dmg": 105.0,  "rate": 0.07,  "price": 2842.0 },
	{ "id": "06_silver",      "name": "Silver Enforcer Minigun",        "dmg": 350.0,  "rate": 0.065, "price": 13202.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Enforcer Minigun",      "dmg": 1050.0,  "rate": 0.06,  "price": 39620.0 },
	{ "id": "08_gold",        "name": "Gold Enforcer Minigun",          "dmg": 3500.0,  "rate": 0.055, "price": 132160.0 },
	{ "id": "09_ruby",        "name": "Ruby Enforcer Minigun",          "dmg": 10500.0,  "rate": 0.05,  "price": 396200.0 },
	{ "id": "10_diamond",     "name": "Diamond Enforcer Minigun",       "dmg": 70000.0,  "rate": 0.045, "price": 3304000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Enforcer Minigun",  "dmg": 175000.0, "rate": 0.04,  "price": 9380000.0 },
	{ "id": "12_spinel",      "name": "Spinel Enforcer Minigun",        "dmg": 17500000.0, "rate": 0.035, "price": 938000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Enforcer Minigun",       "dmg": 1.75e+11, "rate": 0.03,  "price": 9.38e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Enforcer Minigun",     "dmg": 1.75e+16, "rate": 0.025, "price": 9.38e+17 },
	{ "id": "15_onyx",        "name": "Onyx Enforcer Minigun",          "dmg": 1.75e+24, "rate": 0.02,  "price": 9.38e+25 }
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
	var equip_script = load("res://mods-unpacked/gareth-debt_executioner_mod/scripts/debt_executioner_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")

	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "debt_executioner_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Corporate enforcement minigun.\nRapid rotary kinetic fire.\nDamage: %s | Cycle Rate: %.3fs" % [_fmt_num(float(t["dmg"])), float(t["rate"])]

		var tex_path := "res://mods-unpacked/gareth-debt_executioner_mod/textures/minigun_%s.png" % t["id"]
		item.itemTexture = _load_image_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = t["dmg"]
		equip.fire_rate = t["rate"]
		item.itemEquipEffect = equip

		var buy = buy_script.new()
		item.itemBuyEffect = buy
		var pickup = pickup_script.new()
		item.itemPickupEffect = pickup
		item.pickupSound = pickup_sound

		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["price"] * 0.5
		item.itemUnlocked = true
		item.itemType = "debt_executioner"

		all_debt_items.append(item)

		if item_unlocks:
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)

	if all_debt_items.size() > 0:
		starter_weapon = all_debt_items[0]

	ModLoaderLog.info("15 Debt Executioner Minigun tiers registered into equipment shop.", MOD_DIR)

func _register_profession() -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-debt_executioner_mod/scripts/debt_executioner_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Debt Executioner"
	p.description = "Corporate enforcer with late-game loadouts.\nStarts with -$50,000,000 debt balance.\nMeet quotas or corporate Repo Drones hunt you down."

	var icon_path := "res://mods-unpacked/gareth-debt_executioner_mod/textures/debt_executioner_icon.png"
	var icon_tex = _load_image_texture(icon_path)
	if icon_tex:
		p.image = icon_tex

	pm.all_professions[106] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("Debt Executioner Class (ID 106) registered cleanly.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
