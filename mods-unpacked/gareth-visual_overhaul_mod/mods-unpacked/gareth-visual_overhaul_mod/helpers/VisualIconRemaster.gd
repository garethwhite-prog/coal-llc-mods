class_name VisualIconRemaster
extends RefCounted

const ASSETS := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/VisualAssets.gd")
const HD_TEX := preload("res://mods-unpacked/gareth-visual_overhaul_mod/helpers/HDScaledTexture2D.gd")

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
	"diagonal seams": "worlds/world_diagonal_seams.jpg",
	"voxel overworld": "worlds/world_voxel_overworld.jpg",
	"windows xp bliss": "worlds/world_xp_bliss.jpg",
	"xp bliss": "worlds/world_xp_bliss.jpg"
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
static var _wrapped_ore_tex: Dictionary = {}
static var _orig_world_tex: Dictionary = {}
static var _orig_class_tex: Dictionary = {}

static func _get_wrapped_ore_texture(rel_path: String) -> Texture2D:
	if _wrapped_ore_tex.has(rel_path):
		return _wrapped_ore_tex[rel_path]
	var raw_tex: Texture2D = ASSETS.get_texture(rel_path)
	if raw_tex == null:
		return null
	var wrapped: Texture2D = HD_TEX.wrap(raw_tex, 16)
	_wrapped_ore_tex[rel_path] = wrapped
	return wrapped

static func apply_all(enabled: bool) -> void:
	_apply_ores(enabled)
	_apply_worlds(enabled)
	_apply_classes(enabled)
	refresh_live_inventories(enabled)
	_wrap_all_oversized_mod_items()

static func _wrap_item_if_oversized(item) -> void:
	if not item or not ("itemTexture" in item) or item.itemTexture == null:
		return
	var tex: Texture2D = item.itemTexture
	if "source_texture" in tex:
		return
	if tex.get_width() > 22 or tex.get_height() > 22:
		item.itemTexture = HD_TEX.wrap(tex, 16)

static func _wrap_all_oversized_mod_items() -> void:
	if not Gvars:
		return
	if "item_unlocks" in Gvars and Gvars.item_unlocks:
		var iu = Gvars.item_unlocks
		for list_prop in ["all_items", "all_sellables"]:
			if list_prop in iu and iu.get(list_prop) is Array:
				for it in iu.get(list_prop):
					_wrap_item_if_oversized(it)
	for g_prop in ["resources_to_save", "all_sellables"]:
		if g_prop in Gvars and Gvars.get(g_prop) is Array:
			for it in Gvars.get(g_prop):
				_wrap_item_if_oversized(it)

static func refresh_live_inventories(enabled: bool) -> void:
	if not Gvars:
		return
	for inv_prop in ["playerInventory", "stockpileInventory"]:
		if inv_prop in Gvars and Gvars.get(inv_prop):
			var inv = Gvars.get(inv_prop)
			if "items" in inv and inv.items is Array:
				for inv_item in inv.items:
					if inv_item and ("item" in inv_item) and inv_item.item:
						var rp: String = str(inv_item.item.resource_path)
						if ORE_MAP.has(rp):
							if enabled:
								var hd_tex: Texture2D = _get_wrapped_ore_texture(str(ORE_MAP[rp]))
								if hd_tex != null:
									inv_item.item.itemTexture = hd_tex
							elif _orig_ore_tex.has(rp):
								inv_item.item.itemTexture = _orig_ore_tex[rp]
						else:
							_wrap_item_if_oversized(inv_item.item)

static func normalize_pickup_sprites(pickup_obj) -> void:
	if not is_instance_valid(pickup_obj):
		return
	if "pickupItem" in pickup_obj and pickup_obj.pickupItem:
		_wrap_item_if_oversized(pickup_obj.pickupItem)
	if not ("sprites" in pickup_obj):
		return
	for spr in pickup_obj.sprites:
		if not is_instance_valid(spr) or not (spr is Sprite2D):
			continue
		var s := spr as Sprite2D
		if not s.has_meta("hd_base_scale"):
			s.set_meta("hd_base_scale", s.scale)
		var base_sc: Vector2 = s.get_meta("hd_base_scale")
		var tex: Texture2D = s.texture
		if tex != null and not ("source_texture" in tex) and (tex.get_width() > 22 or tex.get_height() > 22):
			tex = HD_TEX.wrap(tex, 16)
			s.texture = tex
		if tex != null:
			var max_dim: int = maxi(tex.get_width(), tex.get_height())
			if max_dim > 22:
				s.scale = base_sc * (16.0 / float(max_dim))
				s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			elif "source_texture" in tex:
				s.scale = base_sc
				s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			else:
				s.scale = base_sc
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func normalize_flying_item(node) -> void:
	if not is_instance_valid(node):
		return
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
	if "itemTexture" in node and node.itemTexture != null:
		node.itemTexture = HD_TEX.wrap(node.itemTexture, 16)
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
		var tex: Texture2D = s.texture if s.texture != null else (node.get("itemTexture") as Texture2D)
		if tex != null and not ("source_texture" in tex) and (tex.get_width() > 22 or tex.get_height() > 22):
			tex = HD_TEX.wrap(tex, 16)
		if tex != null:
			s.texture = tex
		var max_dim: int = maxi(tex.get_width(), tex.get_height()) if tex != null else 16
		s.scale = base_sc * (9.5 / float(maxi(16, max_dim)))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		scaled_any = true
	if not scaled_any and (node is Node2D):
		(node as Node2D).scale = Vector2.ONE * (9.5 / 16.0)

static func normalize_all_mine_pickups(mine) -> void:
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

static func normalize_world_item_node(node) -> void:
	if not is_instance_valid(node):
		return
	if "sprites" in node and "pickupItem" in node:
		normalize_pickup_sprites(node)
		return
	if "itemTexture" in node and "destination_coords" in node:
		normalize_flying_item(node)

static func normalize_player_equipped_sprite(player_obj) -> void:
	if not is_instance_valid(player_obj) or not ("equipped_item_sprite" in player_obj):
		return
	if "item_equipped" in player_obj and player_obj.item_equipped:
		_wrap_item_if_oversized(player_obj.item_equipped)
	var s = player_obj.equipped_item_sprite
	if not is_instance_valid(s) or not (s is Sprite2D):
		return
	var spr := s as Sprite2D
	var tex: Texture2D = spr.texture
	if tex != null and not ("source_texture" in tex) and (tex.get_width() > 22 or tex.get_height() > 22):
		tex = HD_TEX.wrap(tex, 16)
		spr.texture = tex
	if tex != null and ("source_texture" in tex):
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Keep scale.x = 1.0 and preserve +/-1.0 flip sign on scale.y set by player_2.gd make_sprite_follow_mouse()
	spr.scale.x = 1.0
	spr.scale.y = -1.0 if spr.scale.y < 0.0 else 1.0

static func normalize_pickaxe_pointer(pickaxe_obj) -> void:
	if not is_instance_valid(pickaxe_obj) or not ("pointer" in pickaxe_obj):
		return
	var p = pickaxe_obj.pointer
	if not is_instance_valid(p) or not (p is Sprite2D):
		return
	var spr := p as Sprite2D
	var tex: Texture2D = spr.texture
	if tex != null and not ("source_texture" in tex) and (tex.get_width() > 22 or tex.get_height() > 22):
		tex = HD_TEX.wrap(tex, 16)
		spr.texture = tex
	if tex != null and ("source_texture" in tex):
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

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
			var hd_tex: Texture2D = _get_wrapped_ore_texture(str(ORE_MAP[res_path]))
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
