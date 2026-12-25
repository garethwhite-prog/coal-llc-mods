extends Node

const MOD_DIR := "gareth-chrono_industrialist_mod"

var starter_weapon = null
var all_chrono_items: Array = []

const TIER_DATA := [
	{ "id": "01_shoddy",      "name": "Shoddy Chrono Harvester",        "dmg": 18.0,    "rate": 0.18,  "price": 150.0 },
	{ "id": "02_copper",      "name": "Copper Chrono Harvester",        "dmg": 31.5,   "rate": 0.19,  "price": 470.0 },
	{ "id": "03_iron",        "name": "Iron Chrono Harvester",          "dmg": 45.0,   "rate": 0.18,  "price": 670.0 },
	{ "id": "04_sapphire",    "name": "Sapphire Chrono Harvester",      "dmg": 90.0,   "rate": 0.17,  "price": 1360.0 },
	{ "id": "05_emerald",     "name": "Emerald Chrono Harvester",       "dmg": 135.0,   "rate": 0.16,  "price": 2030.0 },
	{ "id": "06_silver",      "name": "Silver Chrono Harvester",        "dmg": 450.0,   "rate": 0.15,  "price": 9430.0 },
	{ "id": "07_amethyst",    "name": "Amethyst Chrono Harvester",      "dmg": 1350.0,   "rate": 0.14,  "price": 28300.0 },
	{ "id": "08_gold",        "name": "Gold Chrono Harvester",          "dmg": 4500.0,   "rate": 0.13,  "price": 94400.0 },
	{ "id": "09_ruby",        "name": "Ruby Chrono Harvester",          "dmg": 13500.0,  "rate": 0.12,  "price": 283000.0 },
	{ "id": "10_diamond",     "name": "Diamond Chrono Harvester",       "dmg": 90000.0,  "rate": 0.11,  "price": 2360000.0 },
	{ "id": "11_pinkdiamond", "name": "Pink Diamond Chrono Harvester",  "dmg": 225000.0,  "rate": 0.10,  "price": 6700000.0 },
	{ "id": "12_spinel",      "name": "Spinel Chrono Harvester",        "dmg": 22500000.0,  "rate": 0.09,  "price": 670000000.0 },
	{ "id": "13_uranium",     "name": "Uranium Chrono Harvester",       "dmg": 2.25e+11,  "rate": 0.08,  "price": 6.7e+12 },
	{ "id": "14_moonstone",   "name": "Moonstone Chrono Harvester",     "dmg": 2.25e+16, "rate": 0.07,  "price": 6.7e+17 },
	{ "id": "15_onyx",        "name": "Onyx Chrono Harvester",          "dmg": 2.25e+24, "rate": 0.06,  "price": 6.7e+25 }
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
	var equip_script = load("res://mods-unpacked/gareth-chrono_industrialist_mod/scripts/chrono_industrialist_equip.gd")
	var pickup_sound = load("res://assets/sound/sound effects/SwordThud.wav")

	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")

	for t in TIER_DATA:
		var item = item_script.new()
		item.itemID = "chrono_drill_" + t["id"]
		item.itemName = t["name"]
		item.itemDescription = "Temporal excavation harvester.\nGolden-cyan chronometric beam triggers Clockwork Stasis Fields, Temporal Echo aftershocks & Shift Time Rewind every 6th strike.\nDamage: %s | Strike Cycle: %.2fs" % [_fmt_num(float(t["dmg"])), float(t["rate"])]

		var tex_path := "res://mods-unpacked/gareth-chrono_industrialist_mod/textures/chrono_drill_%s.png" % t["id"]
		item.itemTexture = _load_image_texture(tex_path)

		var equip = equip_script.new()
		equip.damage = t["dmg"]
		equip.strike_rate = t["rate"]
		item.itemEquipEffect = equip

		var buy = buy_script.new()
		item.itemBuyEffect = buy
		var pickup = pickup_script.new()
		item.itemPickupEffect = pickup
		item.pickupSound = pickup_sound

		item.itemBuyPrice = t["price"]
		item.itemSellPrice = t["price"] * 0.5
		item.itemUnlocked = true
		item.itemType = "chrono_drill"

		all_chrono_items.append(item)

		if item_unlocks:
			if not (item in item_unlocks.all_equipment_items):
				item_unlocks.all_equipment_items.append(item)

	if all_chrono_items.size() > 0:
		starter_weapon = all_chrono_items[0]

	ModLoaderLog.info("15 Chrono-Industrialist Harvester tiers registered into equipment shop.", MOD_DIR)

func _register_profession() -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	var prof_script = load("res://mods-unpacked/gareth-chrono_industrialist_mod/scripts/chrono_industrialist_profession.gd")
	var p = prof_script.new()
	p.profession_name = "Chrono-Industrialist"
	p.description = "Temporal excavation engineer.\nChronometric beam triggers Clockwork Stasis Fields, Temporal Echoes & Shift Clock Rewind every 6th hit.\nStarts with the Shoddy Chrono Harvester."

	var icon_path := "res://mods-unpacked/gareth-chrono_industrialist_mod/textures/chrono_industrialist_icon.png"
	var icon_tex = _load_image_texture(icon_path)
	if icon_tex:
		p.image = icon_tex

	pm.all_professions[107] = { "profession": p, "is_unlocked": true }
	ModLoaderLog.info("Chrono-Industrialist Class (ID 107) registered cleanly.", MOD_DIR)

func _fmt_num(val: float) -> String:
	if val < 1000.0:
		return "%.0f" % val
	const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var tier: int = int(floor(log(val) / log(1000.0)))
	if tier < SUFFIXES.size():
		return "%.2f%s" % [val / pow(1000.0, float(tier)), SUFFIXES[tier]]
	var exp10: int = int(floor(log(val) / log(10.0)))
	return "%.2fe+%d" % [val / pow(10.0, float(exp10)), exp10]
