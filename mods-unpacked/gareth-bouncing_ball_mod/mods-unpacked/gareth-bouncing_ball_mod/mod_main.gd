extends Node

const MOD_DIR := "gareth-bouncing_ball_mod"

var starter_weapon = null
var all_ball_items: Array = []

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Bouncing Ball",        "dmg": 30.0,    "rad": 3.2,  "price": 0.0 },
	{ "id": "02_copper",      "name": "Copper Bouncing Ball",        "dmg": 52.5,   "rad": 3.6,  "price": 470.0 },
	{ "id": "03_iron",        "name": "Iron Bouncing Ball",          "dmg": 75.0,   "rad": 4.0,  "price": 670.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Bouncing Ball",      "dmg": 150.0,   "rad": 4.4,  "price": 1360.0 },
	{ "id": "05_emerald",     "name": "Emerald Bouncing Ball",       "dmg": 225.0,   "rad": 4.8,  "price": 2030.0 },
	{ "id": "06_silver",      "name": "Silver Bouncing Ball",        "dmg": 750.0,   "rad": 5.2,  "price": 9430.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Bouncing Ball",      "dmg": 2250.0,   "rad": 5.7,  "price": 28300.0 },
	{ "id": "08_gold",        "name": "Gold Bouncing Ball",          "dmg": 7500.0,  "rad": 6.2,  "price": 94400.0 },
	{ "id": "09_ruby",        "name": "Ruby Bouncing Ball",          "dmg": 22500.0,  "rad": 6.8,  "price": 283000.0 },
	{ "id": "10_diamond",     "name": "Diamond Bouncing Ball",       "dmg": 150000.0,  "rad": 7.4,  "price": 2360000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Bouncing Ball",  "dmg": 375000.0,  "rad": 8.0, "price": 6700000.0 },
	{ "id": "12_spinel",      "name": "Spinel Bouncing Ball",        "dmg": 37500000.0,  "rad": 8.6, "price": 670000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Bouncing Ball",       "dmg": 3.75e+11,  "rad": 9.2, "price": 6.7e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Bouncing Ball",     "dmg": 3.75e+16, "rad": 9.8, "price": 6.7e+17 },
	{ "id": "15_onyx",        "name": "Onyx Bouncing Ball",          "dmg": 3.75e+24, "rad": 10.5, "price": 6.7e+25 }
]

static var _tex_cache: Dictionary = {}

func _load_image_texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			_tex_cache[path] = res
			return res
	if FileAccess.file_exists(path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if bytes.size() > 8:
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				var tex := ImageTexture.create_from_image(img)
				_tex_cache[path] = tex
				return tex
	return null

func _ready() -> void:
	_register_weapon_tiers()
	_register_profession()

func _register_weapon_tiers() -> void:
	var item_script = load("res://resources/Items/Scripts/Item.gd")
	var buy_script = load("res://resources/BuyEffects/Scripts/AddToInventory.gd")
	var pickup_script = load("res://resources/PickupEffects/Scripts/PickupToInventory.gd")
	var equip_script = load("res://mods-unpacked/gareth-bouncing_ball_mod/scripts/bouncing_ball_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")

	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "bouncing_ball_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Chaotic kinetic sphere ordnance.\nRebounds off cavern walls before detonating.\nDamage: %s | Blast Radius: %.1f tiles" % [_fmt_num(float(t["dmg"])), float(t["rad"])]

		var tex_path := "res://mods-unpacked/gareth-bouncing_ball_mod/textures/ball_%s.png" % t["id"]
		item.itemTexture = _load_image_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = t["dmg"]
		equip.radius = t["rad"]
		item.itemEquipEffect = equip

		var buy = buy_script.new()
		item.itemBuyEffect = buy
		var pickup = pickup_script.new()
		item.itemPickupEffect = pickup
		item.pickupSound = pickup_sound

		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["price"] * 0.5
		item.itemUnlocked = true
		item.itemType = "bouncing_ball"

		all_ball_items.append(item)

		if item_unlocks:
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)

	if all_ball_items.size() > 0:
		starter_weapon = all_ball_items[0]

	ModLoaderLog.info("15 Bouncing Ball tiers registered into equipment shop.", MOD_DIR)

func _register_profession() -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-bouncing_ball_mod/scripts/bouncing_ball_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Bouncing Ball"
	p.description = "Specialist in chaotic kinetic sphere ordnance.\nBouncy balls rebound off solid cavern walls before detonating.\nStarts with the Shoddy Bouncing Ball."

	var icon_path := "res://mods-unpacked/gareth-bouncing_ball_mod/textures/bouncing_ball_icon.png"
	var icon_tex = _load_image_texture(icon_path)
	if icon_tex:
		p.image = icon_tex

	pm.all_professions[103] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("Bouncing Ball Class (ID 103) registered cleanly.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
