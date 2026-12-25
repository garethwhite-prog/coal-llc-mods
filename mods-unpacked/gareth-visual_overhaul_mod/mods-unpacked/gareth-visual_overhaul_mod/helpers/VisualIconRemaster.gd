class_name VisualIconRemaster
extends RefCounted

const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")

const ORE_MAP: Dictionary = {
	"res://resources/Items/Coal.tres": "ores/ore_coal.png",
	"res://resources/Items/cash.tres": "ores/ore_cash.png",
	"res://resources/Items/Minerals/Copper.tres": "ores/ore_copper.png",
	"res://resources/Items/Minerals/Iron.tres": "ores/ore_iron.png",
	"res://resources/Items/Minerals/Silver.tres": "ores/ore_silver.png",
	"res://resources/Items/Minerals/Gold.tres": "ores/ore_gold.png",
	"res://resources/Items/Gems/Sapphire.tres": "ores/ore_sapphire.png",
	"res://resources/Items/Gems/Emerald.tres": "ores/ore_emerald.png",
	"res://resources/Items/Gems/Amethyst.tres": "ores/ore_amethyst.png",
	"res://resources/Items/Gems/Ruby.tres": "ores/ore_ruby.png",
	"res://resources/Items/Gems/Diamond.tres": "ores/ore_diamond.png",
	"res://resources/Items/Gems/PinkDiamond.tres": "ores/ore_pinkdiamond.png",
	"res://resources/Items/Gems/Spinel.tres": "ores/ore_spinel.png",
	"res://resources/Items/Gems/Uranium.tres": "ores/ore_uranium.png",
	"res://resources/Items/Gems/Moonstone.tres": "ores/ore_moonstone.png",
	"res://resources/Items/Gems/Onyx.tres": "ores/ore_onyx.png"
}

const WORLD_MAP: Dictionary = {
	"standard": "worlds/world_standard.jpg",
	"funnel": "worlds/world_funnel.jpg",
	"tight funnel": "worlds/world_tight_funnel.jpg",
	"sky mine": "worlds/world_sky_mine.jpg",
	"sparse": "worlds/world_sparse.jpg",
	"shallow": "worlds/world_shallow.jpg",
	"sparse sky mine": "worlds/world_sky_mine_sparse.jpg",
	"sky mine sparse": "worlds/world_sky_mine_sparse.jpg",
	"lost expedition": "worlds/world_lost_expedition.jpg",
	"the lost expedition": "worlds/world_lost_expedition.jpg",
	"tectonic faultline": "worlds/world_tectonic_faultline.jpg",
	"the living canvas": "worlds/world_living_canvas.jpg",
	"living canvas": "worlds/world_living_canvas.jpg",
	"the abyssal trench": "worlds/world_abyssal_trench.jpg",
	"abyssal trench": "worlds/world_abyssal_trench.jpg",
	"diagonal seams": "worlds/world_diagonal_seams.jpg"
}

const CLASS_MAP: Dictionary = {
	"internship": "classes/class_internship.png",
	"shaman": "classes/class_shaman.png",
	"gunslinger": "classes/class_gunslinger.png",
	"wizard": "classes/class_wizard.png",
	"barbarian": "classes/class_barbarian.png",
	"lone ranger": "classes/class_lone_ranger.png",
	"demolitionist": "classes/class_demolitionist.png",
	"waterbender": "classes/class_waterbender.png",
	"maverick": "classes/class_maverick.png",
	"lumberjack": "classes/class_lumberjack.png",
	"destructor": "classes/class_destructor.png",
	"mule": "classes/class_mule.png",
	"generalist": "classes/class_generalist.png",
	"assassin": "classes/class_assassin.png",
	"firestarter": "classes/class_firestarter.png",
	"tanker": "classes/class_tanker.png",
	"orbist": "classes/class_orbist.png",
	"ultimate destructor": "classes/class_ultimate_destructor.png",
	"martial artist": "classes/class_martial_artist.png",
	"shotgunner": "classes/class_shotgunner.png",
	"generalist+": "classes/class_generalist_plus.png",
	"generalist plus": "classes/class_generalist_plus.png",
	"knight": "classes/class_knight.png",
	"jedi": "classes/class_jedi.png",
	"bouncing demolitionist": "classes/class_bouncing_demolitionist.png",
	"rainbow sinclairity": "classes/class_rainbow_sinclairity.png",
	"void siphon": "classes/class_void_siphon.png",
	"debt executioner": "classes/class_debt_executioner.png",
	"chrono-industrialist": "classes/class_chrono_industrialist.png",
	"chrono industrialist": "classes/class_chrono_industrialist.png",
	"gravitational dreadnought": "classes/class_gravitational_dreadnought.png",
	"tectonic fracker": "classes/class_tectonic_fracker.png"
}

static var _orig_ore_tex: Dictionary = {}
static var _orig_world_tex: Dictionary = {}
static var _orig_class_tex: Dictionary = {}

static func apply_all(enabled: bool) -> void:
	_apply_ores(enabled)
	_apply_worlds(enabled)
	_apply_classes(enabled)
	refresh_live_inventories(enabled)

static func refresh_live_inventories(enabled: bool) -> void:
	if not enabled or not Gvars:
		return
	for inv_prop in ["playerInventory", "stockpileInventory"]:
		if inv_prop in Gvars and Gvars.get(inv_prop):
			var inv = Gvars.get(inv_prop)
			if "items" in inv and inv.items is Array:
				for inv_item in inv.items:
					if inv_item and ("item" in inv_item) and inv_item.item:
						var rp: String = str(inv_item.item.resource_path)
						if ORE_MAP.has(rp):
							var hd_tex: Texture2D = ASSETS.get_texture(str(ORE_MAP[rp]))
							if hd_tex != null:
								inv_item.item.itemTexture = hd_tex

static func normalize_pickup_sprites(pickup_obj) -> void:
	if not is_instance_valid(pickup_obj) or not ("sprites" in pickup_obj):
		return
	for spr in pickup_obj.sprites:
		if not is_instance_valid(spr) or not (spr is Sprite2D):
			continue
		var s := spr as Sprite2D
		if not s.has_meta("hd_base_scale"):
			s.set_meta("hd_base_scale", s.scale)
		var base_sc: Vector2 = s.get_meta("hd_base_scale")
		var tex: Texture2D = s.texture
		if tex != null:
			var max_dim: int = maxi(tex.get_width(), tex.get_height())
			if max_dim > 22:
				var factor: float = 16.0 / float(max_dim)
				s.scale = base_sc * factor
				s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			else:
				s.scale = base_sc
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func normalize_all_mine_pickups(mine: Node) -> void:
	if not is_instance_valid(mine):
		return
	for child in mine.get_children():
		normalize_world_item_node(child)
	var ld = mine.find_child("LootDrops", true, false)
	if is_instance_valid(ld):
		for child in ld.get_children():
			normalize_pickup_sprites(child)
	else:
		for child in mine.find_children("*", "RigidBody2D", true, false):
			if "sprites" in child and "pickupItem" in child:
				normalize_pickup_sprites(child)

static func normalize_world_item_node(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if "sprites" in node and "pickupItem" in node:
		normalize_pickup_sprites(node)
		return
	# Normalize FlyingItem.tscn (spawned via Stockpile.add_sibling when depositing ore: compact 9x9 translucent wisp, capped cleanly!)
	if "itemTexture" in node and "destination_coords" in node:
		var parent_n: Node = node.get_parent()
		if is_instance_valid(parent_n):
			var active_flying: int = 0
			for sib in parent_n.get_children():
				if is_instance_valid(sib) and ("destination_coords" in sib) and not sib.is_queued_for_deletion():
					active_flying += 1
			if active_flying > 8:
				node.visible = false
				node.queue_free()
				return
		if node is CanvasItem:
			(node as CanvasItem).modulate.a = 0.38
		var scaled_any: bool = false
		for child in node.find_children("*", "Sprite2D", true, false):
			var s := child as Sprite2D
			if not is_instance_valid(s):
				continue
			if not s.has_meta("hd_base_scale"):
				s.set_meta("hd_base_scale", s.scale)
			var base_sc: Vector2 = s.get_meta("hd_base_scale")
			var tex: Texture2D = s.texture if s.texture != null else (node.itemTexture as Texture2D)
			var max_dim: int = maxi(tex.get_width(), tex.get_height()) if tex != null else 16
			s.scale = base_sc * (9.5 / float(maxi(16, max_dim)))
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			scaled_any = true
		if node is Sprite2D:
			var s0 := node as Sprite2D
			if not s0.has_meta("hd_base_scale"):
				s0.set_meta("hd_base_scale", s0.scale)
			var b0: Vector2 = s0.get_meta("hd_base_scale")
			var t0: Texture2D = s0.texture if s0.texture != null else (node.itemTexture as Texture2D)
			var m0: int = maxi(t0.get_width(), t0.get_height()) if t0 != null else 16
			s0.scale = b0 * (9.5 / float(maxi(16, m0)))
			s0.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			scaled_any = true
		if not scaled_any and (node is Node2D):
			var n2 := node as Node2D
			var t_fb: Texture2D = node.itemTexture as Texture2D
			var m_fb: int = maxi(t_fb.get_width(), t_fb.get_height()) if t_fb != null else 16
			n2.scale = Vector2.ONE * (9.5 / float(maxi(16, m_fb)))

static func normalize_player_equipped_sprite(player_obj) -> void:
	if not is_instance_valid(player_obj) or not ("equipped_item_sprite" in player_obj):
		return
	var s = player_obj.equipped_item_sprite
	if not is_instance_valid(s) or not (s is Sprite2D):
		return
	var spr := s as Sprite2D
	if not spr.has_meta("hd_base_scale"):
		spr.set_meta("hd_base_scale", spr.scale)
	var base_sc: Vector2 = spr.get_meta("hd_base_scale")
	var tex: Texture2D = spr.texture
	if tex != null:
		var max_dim: int = maxi(tex.get_width(), tex.get_height())
		if max_dim > 28:
			var factor: float = 18.0 / float(max_dim)
			spr.scale = base_sc * factor
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		else:
			spr.scale = base_sc
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func _apply_ores(enabled: bool) -> void:
	for res_path in ORE_MAP.keys():
		if not ResourceLoader.exists(res_path):
			continue
		var item = load(res_path)
		if not item or not ("itemTexture" in item):
			continue
		if not _orig_ore_tex.has(res_path):
			_orig_ore_tex[res_path] = item.itemTexture
		if enabled:
			var hd_tex: Texture2D = ASSETS.get_texture(str(ORE_MAP[res_path]))
			if hd_tex != null:
				item.itemTexture = hd_tex
		else:
			item.itemTexture = _orig_ore_tex[res_path]

static func _apply_worlds(enabled: bool) -> void:
	if not Gvars or not ("level_manager" in Gvars) or not Gvars.level_manager:
		return
	var lm = Gvars.level_manager
	if not ("all_levels" in lm) or not (lm.all_levels is Dictionary):
		return
	for lvl_key in lm.all_levels.keys():
		var entry = lm.all_levels[lvl_key]
		if not (entry is Dictionary) or not entry.has("level"):
			continue
		var gl = entry["level"]
		if not gl or not ("level_name" in gl) or not ("level_image" in gl):
			continue
		var lname: String = str(gl.level_name).strip_edges().to_lower()
		if not WORLD_MAP.has(lname):
			continue
		if not _orig_world_tex.has(lvl_key):
			_orig_world_tex[lvl_key] = gl.level_image
		if enabled:
			var hd_tex: Texture2D = ASSETS.get_texture(str(WORLD_MAP[lname]))
			if hd_tex != null:
				gl.level_image = hd_tex
		else:
			gl.level_image = _orig_world_tex[lvl_key]

static func _apply_classes(enabled: bool) -> void:
	if not Gvars or not ("profession_manager" in Gvars) or not Gvars.profession_manager:
		return
	var pm = Gvars.profession_manager
	if not ("all_professions" in pm) or not (pm.all_professions is Dictionary):
		return
	for p_key in pm.all_professions.keys():
		var entry = pm.all_professions[p_key]
		if not (entry is Dictionary) or not entry.has("profession"):
			continue
		var prof = entry["profession"]
		if not prof or not ("profession_name" in prof) or not ("image" in prof):
			continue
		var pname: String = str(prof.profession_name).strip_edges().to_lower()
		if not CLASS_MAP.has(pname):
			continue
		if not _orig_class_tex.has(p_key):
			_orig_class_tex[p_key] = prof.image
		if enabled:
			var hd_tex: Texture2D = ASSETS.get_texture(str(CLASS_MAP[pname]))
			if hd_tex != null:
				prof.image = hd_tex
		else:
			prof.image = _orig_class_tex[p_key]
