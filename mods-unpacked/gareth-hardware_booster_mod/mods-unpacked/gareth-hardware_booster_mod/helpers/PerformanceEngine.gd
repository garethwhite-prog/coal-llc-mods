class_name HardwarePerformanceEngine
extends RefCounted

const OVERLAY_SCRIPT := preload("res://mods-unpacked/gareth-hardware_booster_mod/helpers/TileEffectOverlay.gd")
const MEGA_BOMB_RADIUS_THRESHOLD: float = 20.0
const MEGA_BOMB_TILES_PER_TICK: int = 1400
const LOOT_MERGE_RADIUS_SQ: float = 56.0 * 56.0
const LOOT_CACHE_PER_TYPE: int = 12
const LOAD_CHUNKS_INTERVAL: int = 8
const LOOT_FREEZE_INTERVAL: int = 15

# Stratum-indexed generative tile tables (built once)
static var _tables_ready: bool = false
static var _lvl_tile_enums: Array = []       # Array[PackedInt32Array]
static var _lvl_coal_enums: Array = []       # Array[PackedInt32Array]
static var _lvl_thresholds: Array = []       # Array[PackedFloat32Array]
static var _lvl_noise_z: Array = []          # Array[PackedFloat32Array]
static var _tile_max_health: PackedFloat64Array = PackedFloat64Array()
static var _tile_breakable: PackedByteArray = PackedByteArray()

# Runtime performance state
static var _mega_bombs: Array = []
static var _recent_loot_by_path: Dictionary = {}
static var _item_res_cache: Dictionary = {}
static var _stockpile_inv_cache: Inventory = null
static var _load_chunks_tick: int = 0
static var _loot_freeze_tick: int = 0

static func _ensure_tables() -> void:
	if _tables_ready:
		return
	_tables_ready = true

	var num_tiles: int = TileMapChunk.Tiles.size()
	_tile_max_health.resize(num_tiles)
	_tile_breakable.resize(num_tiles)
	for t_idx in range(num_tiles):
		if TileMapChunk.TILE_PROPERTIES.has(t_idx):
			var props: Dictionary = TileMapChunk.TILE_PROPERTIES[t_idx]
			var brk: bool = bool(props.get("breakable", false))
			_tile_breakable[t_idx] = 1 if brk else 0
			_tile_max_health[t_idx] = float(props.get("max_health", 1.0)) if brk else 1.0
		else:
			_tile_breakable[t_idx] = 0
			_tile_max_health[t_idx] = 1.0

	_lvl_tile_enums.resize(20)
	_lvl_coal_enums.resize(20)
	_lvl_thresholds.resize(20)
	_lvl_noise_z.resize(20)
	for lvl in range(20):
		var enums := PackedInt32Array()
		var coals := PackedInt32Array()
		var thresh := PackedFloat32Array()
		var nz := PackedFloat32Array()

		var gen_count: int = TileMapChunk.GENERATIVE_TILES.size()
		for i in range(gen_count):
			var tile_id: int = TileMapChunk.GENERATIVE_TILES[i]
			var props: Dictionary = TileMapChunk.TILE_PROPERTIES[tile_id]
			var mn: int = int(props["min_level"])
			var mx: int = int(props["max_level"])
			if mn <= lvl and mx >= lvl:
				var col: int = i % 16
				var row: int = i / 16
				var coal_id: int = tile_id if (col == 0 or col == 1) else int(TileMapChunk.GENERATIVE_TILES[row * 16 + 1])
				enums.append(tile_id)
				coals.append(coal_id)
				thresh.append(float(props["rarity"]) * 2.0 - 1.0)
				nz.append(float(props["noiseZIndex"]))

		_lvl_tile_enums[lvl] = enums
		_lvl_coal_enums[lvl] = coals
		_lvl_thresholds[lvl] = thresh
		_lvl_noise_z[lvl] = nz

static func generate_chunk_fast(chunk: TileMapChunk, noise: Noise) -> void:
	_ensure_tables()

	var mod_data := {
		"only_coal": false,
		"only_clay": false,
	}
	if Gvars and ("hard_modifier" in Gvars) and Gvars.hard_modifier:
		mod_data = Gvars.hard_modifier._hard_modifier_effect(mod_data)

	var only_coal: bool = bool(mod_data.get("only_coal", false))
	var only_clay: bool = bool(mod_data.get("only_clay", false))
	var is_skymine: bool = Gvars.level in [Gconsts.Level.SKY_MINE, Gconsts.Level.SPARSE_SKY_MINE]
	var is_sparse: bool = Gvars.level in [Gconsts.Level.SPARSE, Gconsts.Level.SPARSE_SKY_MINE]
	var shift_up: int = int(Gvars.bonus_equipment_manager.shift_layers_up)

	chunk.initialise_tiles_array()

	var cs: int = chunk.chunk_size
	var total: int = cs * cs
	var base_x: int = chunk.chunk_id.x * cs
	var base_y: int = chunk.chunk_id.y * cs

	# Fast path: consume pre-computed subterranean chunk directly from 32GB RAM cache!
	if _high_ram_mode and chunk.chunk_id.y >= 1 and _is_standard_predictive_level(int(Gvars.level)):
		var pregen: PackedInt32Array = try_take_pregen_tiles(chunk.chunk_id, total)
		if pregen.size() == total:
			var max_k: int = _tile_max_health.size()
			for idx in range(total):
				var t_id: int = pregen[idx]
				chunk.tiles[idx] = t_id
				chunk.tiles_health[idx] = _tile_max_health[t_id] if (t_id >= 0 and t_id < max_k) else 1.0
				if t_id != TileMapChunk.Tiles.EMPTY:
					chunk.build_tile(idx)
			return

	var lvls := PackedInt32Array()
	lvls.resize(total)
	var out_tiles := PackedInt32Array()
	out_tiles.resize(total)

	# Compute stratum levels on main thread (preserves all custom map lvl_from_global_pos hooks)
	var has_subterranean: bool = false
	for y in range(cs):
		var gy: int = base_y + y
		var row_off: int = y * cs
		for x in range(cs):
			var idx: int = row_off + x
			var xy := Vector2i(base_x + x, gy)
			var lvl: int = chunk.lvl_from_global_pos(xy)
			lvl = chunk.adjust_level_bonus(lvl, shift_up)
			if lvl == -2:
				lvls[idx] = -2
				out_tiles[idx] = chunk.generate_overground_skymine(xy) if is_skymine else chunk.generate_overground(xy)
			else:
				if only_clay:
					lvl = 1
				lvls[idx] = clampi(lvl, 0, 19)
				out_tiles[idx] = 0
				has_subterranean = true

	# Parallel multi-core noise evaluation across rows via WorkerThreadPool
	if has_subterranean:
		var seed_base: int = (chunk.chunk_id.x * 73856093) ^ (chunk.chunk_id.y * 19349663) ^ int(Time.get_ticks_usec() & 0x7FFFFFFF)
		var row_worker := func(row_y: int) -> void:
			var gy: int = base_y + row_y
			var row_off: int = row_y * cs
			var rng: RandomNumberGenerator = null
			if is_sparse:
				rng = RandomNumberGenerator.new()
				rng.seed = seed_base ^ (row_y * 83492791)
			for x in range(cs):
				var idx: int = row_off + x
				var lvl: int = lvls[idx]
				if lvl < 0:
					continue
				var gx: float = float(base_x + x)
				var gyf: float = float(gy)
				var enums: PackedInt32Array = _lvl_coal_enums[lvl] if only_coal else _lvl_tile_enums[lvl]
				var thresh: PackedFloat32Array = _lvl_thresholds[lvl]
				var nz: PackedFloat32Array = _lvl_noise_z[lvl]
				var chosen: int = 0
				var count: int = enums.size()
				for k in range(count):
					if thresh[k] > noise.get_noise_3d(gx, gyf, nz[k]):
						if is_sparse:
							if rng.randf() < 0.5:
								chosen = enums[k]
						else:
							chosen = enums[k]
				out_tiles[idx] = chosen

		var task_id: int = WorkerThreadPool.add_group_task(row_worker, cs, 4, true, "CoalChunkGen")
		WorkerThreadPool.wait_for_group_task_completion(task_id)

	# Commit results to TileMapChunk on main thread
	var max_known: int = _tile_max_health.size()
	for idx in range(total):
		var chosen_tile: int = out_tiles[idx]
		chunk.tiles[idx] = chosen_tile
		if chosen_tile >= 0 and chosen_tile < max_known:
			chunk.tiles_health[idx] = _tile_max_health[chosen_tile]
		else:
			chunk.tiles_health[idx] = 1.0
		if chosen_tile != TileMapChunk.Tiles.EMPTY:
			chunk.build_tile(idx)

static func _get_or_create_overlay(chunk: TileMapChunk) -> Node2D:
	if chunk.has_meta("hb_fx_overlay"):
		var existing = chunk.get_meta("hb_fx_overlay")
		if is_instance_valid(existing):
			return existing
	var overlay := Node2D.new()
	overlay.name = "HBEffectOverlay"
	overlay.z_index = 2
	overlay.set_script(OVERLAY_SCRIPT)
	overlay.chunk = chunk
	var parent_node: Node = chunk.wetness if is_instance_valid(chunk.wetness) else chunk
	parent_node.add_child(overlay)
	chunk.set_meta("hb_fx_overlay", overlay)
	return overlay

static func sync_overlay_visibility(chunk: TileMapChunk) -> void:
	if chunk.has_meta("hb_fx_overlay"):
		var overlay = chunk.get_meta("hb_fx_overlay")
		if is_instance_valid(overlay):
			overlay.visible = (chunk.state != TileMapChunk.States.DISABLED)
			if overlay.visible:
				overlay.mark_dirty()

static func wet_tile_fast(chunk: TileMapChunk, idx: int) -> void:
	if chunk.wet_tiles.has(idx):
		return
	var tile = chunk.tiles[idx]
	if not TileMapChunk.TILE_PROPERTIES[tile]["breakable"]:
		return
	chunk.wet_tiles[idx] = null
	var overlay = _get_or_create_overlay(chunk)
	overlay.mark_dirty()

static func remove_wet_tile_fast(chunk: TileMapChunk, idx: int) -> void:
	if not chunk.wet_tiles.has(idx):
		return
	var spr = chunk.wet_tiles[idx]
	if is_instance_valid(spr):
		spr.queue_free()
	chunk.wet_tiles.erase(idx)
	if chunk.has_meta("hb_fx_overlay"):
		var overlay = chunk.get_meta("hb_fx_overlay")
		if is_instance_valid(overlay):
			overlay.mark_dirty()

static func poison_tile_fast(chunk: TileMapChunk, idx: int, damage: float, ticks: int) -> void:
	var scaled_dmg: float = damage * (1.0 + float(Gvars.passives.poison_damage))
	var tile = chunk.tiles[idx]
	if not TileMapChunk.TILE_PROPERTIES[tile]["breakable"]:
		return
	if not chunk.poison_tiles.has(idx):
		chunk.poison_tiles[idx] = {"damage": scaled_dmg, "poison_idx": chunk.poison_idx, "sprite": null}
		chunk.poison_tiles_set[chunk.poison_idx][idx] = ticks
		var overlay = _get_or_create_overlay(chunk)
		overlay.mark_dirty()
	else:
		if float(chunk.poison_tiles[idx]["damage"]) <= scaled_dmg:
			chunk.poison_tiles[idx]["damage"] = scaled_dmg
			chunk.poison_tiles_set[chunk.poison_tiles[idx]["poison_idx"]][idx] = ticks

static func remove_poison_tile_fast(chunk: TileMapChunk, idx: int) -> void:
	if not chunk.poison_tiles.has(idx):
		return
	var entry: Dictionary = chunk.poison_tiles[idx]
	chunk.poison_tiles_set[entry["poison_idx"]].erase(idx)
	var spr = entry.get("sprite", null)
	if is_instance_valid(spr):
		spr.queue_free()
	chunk.poison_tiles.erase(idx)
	if chunk.has_meta("hb_fx_overlay"):
		var overlay = chunk.get_meta("hb_fx_overlay")
		if is_instance_valid(overlay):
			overlay.mark_dirty()

static func burn_tile_fast(chunk: TileMapChunk, idx: int, damage: float, ticks: int) -> void:
	var scaled_dmg: float = damage * (1.0 + float(Gvars.passives.fire_damage))
	var tile = chunk.tiles[idx]
	if not TileMapChunk.TILE_PROPERTIES[tile]["breakable"]:
		return
	if not chunk.burn_tiles.has(idx):
		chunk.burn_tiles[idx] = {"damage": scaled_dmg, "burn_idx": chunk.burn_idx, "sprite": null}
		chunk.burn_tiles_set[chunk.burn_idx][idx] = ticks
		var overlay = _get_or_create_overlay(chunk)
		overlay.mark_dirty()
	else:
		if float(chunk.burn_tiles[idx]["damage"]) <= scaled_dmg:
			chunk.burn_tiles[idx]["damage"] = scaled_dmg
			chunk.burn_tiles_set[chunk.burn_tiles[idx]["burn_idx"]][idx] = ticks

static func remove_burn_tile_fast(chunk: TileMapChunk, idx: int) -> void:
	if not chunk.burn_tiles.has(idx):
		return
	var entry: Dictionary = chunk.burn_tiles[idx]
	chunk.burn_tiles_set[entry["burn_idx"]].erase(idx)
	var spr = entry.get("sprite", null)
	if is_instance_valid(spr):
		spr.queue_free()
	chunk.burn_tiles.erase(idx)
	if chunk.has_meta("hb_fx_overlay"):
		var overlay = chunk.get_meta("hb_fx_overlay")
		if is_instance_valid(overlay):
			overlay.mark_dirty()

static func should_run_load_chunks() -> bool:
	_load_chunks_tick += 1
	return (_load_chunks_tick % LOAD_CHUNKS_INTERVAL) == 1

static func queue_mega_bomb(tm: TileMapManager, global_pos: Vector2, radius: float, damage: float) -> void:
	var tile_sz: float = float(TileMapManager.TILE_SIZE)
	var center_tile := Vector2(global_pos.x / tile_sz, global_pos.y / tile_sz)
	var top: int = int(ceil((global_pos.y - radius * tile_sz) / tile_sz))
	var bottom: int = int(floor((global_pos.y + radius * tile_sz) / tile_sz))
	var left: int = int(ceil((global_pos.x - radius * tile_sz) / tile_sz))
	var right: int = int(floor((global_pos.x + radius * tile_sz) / tile_sz))
	_mega_bombs.append({
		"tm": tm,
		"cx": center_tile.x,
		"cy": center_tile.y,
		"r_sq": radius * radius,
		"damage": damage,
		"left": left,
		"right": right,
		"cur_y": top,
		"bottom": bottom,
	})

static func process_mega_bombs() -> void:
	if _mega_bombs.is_empty():
		return
	var budget: int = MEGA_BOMB_TILES_PER_TICK
	var i: int = 0
	while i < _mega_bombs.size() and budget > 0:
		var job: Dictionary = _mega_bombs[i]
		var tm = job["tm"]
		if not is_instance_valid(tm) or not tm.is_inside_tree():
			_mega_bombs.remove_at(i)
			continue
		var cx: float = float(job["cx"])
		var cy: float = float(job["cy"])
		var r_sq: float = float(job["r_sq"])
		var dmg: float = float(job["damage"])
		var left: int = int(job["left"])
		var right: int = int(job["right"])
		var bottom: int = int(job["bottom"])
		var y: int = int(job["cur_y"])
		var chunks_created: Dictionary = tm.chunks_created
		while y < bottom and budget > 0:
			var dy: float = cy - float(y)
			var dy_sq: float = dy * dy
			if dy_sq <= r_sq:
				var max_dx: float = sqrt(r_sq - dy_sq)
				var row_l: int = maxi(left, int(ceil(cx - max_dx)))
				var row_r: int = mini(right, int(floor(cx + max_dx)) + 1)
				for x in range(row_l, row_r):
					var coord := Vector2i(x, y)
					if chunks_created.has(tm.get_chunk_id(coord)):
						tm.damageTileCoords(coord, dmg)
						budget -= 1
			y += 1
		job["cur_y"] = y
		if y >= bottom:
			_mega_bombs.remove_at(i)
		else:
			i += 1

static func should_run_loot_freeze() -> bool:
	_loot_freeze_tick += 1
	return (_loot_freeze_tick % LOOT_FREEZE_INTERVAL) == 1

static func _get_cached_item(item_res_path: String) -> Item:
	if _item_res_cache.has(item_res_path):
		return _item_res_cache[item_res_path]
	var loaded = load(item_res_path)
	if loaded is Item:
		_item_res_cache[item_res_path] = loaded
		return loaded
	return null

static func on_drop_loot_fast(mgr: LootDropsManager, pos: Vector2, item_res_path: String, count: float, dropped_by_player: bool) -> void:
	var item_res: Item = _get_cached_item(item_res_path)
	if item_res == null:
		return

	if mgr.straight_to_stockpile and (item_res.itemType in ["gem", "mineral", "coal"]):
		if _stockpile_inv_cache == null:
			_stockpile_inv_cache = load("res://resources/Inventories/Stockpile.tres")
		if _stockpile_inv_cache:
			_stockpile_inv_cache.addToInventory(item_res, count)
		return

	var over_cap: bool = (Gvars.live_loot_count > Gvars.settings.max_item_drops) and (not dropped_by_player)

	# O(1) recent-drop merge (merges nearby drops immediately, or anywhere when over cap)
	if not dropped_by_player:
		var bucket: Array = _recent_loot_by_path.get(item_res_path, [])
		var merge_target: ItemPickup = null
		for idx in range(bucket.size() - 1, -1, -1):
			var cand = bucket[idx]
			if not is_instance_valid(cand) or not cand.is_inside_tree() or cand.being_merged or (not cand.visible):
				bucket.remove_at(idx)
				continue
			if over_cap:
				merge_target = cand
				break
			if cand.position.distance_squared_to(pos) <= LOOT_MERGE_RADIUS_SQ:
				merge_target = cand
				break

		if merge_target != null:
			merge_target.count += count
			if over_cap:
				merge_target.position = pos
				merge_target.angular_velocity = randf_range(-10.0, 10.0)
				merge_target.linear_velocity = Vector2(merge_target.angular_velocity, randf_range(-60.0, -100.0))
			return

		if over_cap:
			# Fallback scan if cache missed an older drop
			for loot in mgr.loot_drops.get_children():
				if loot is ItemPickup and not loot.being_merged and loot.visible and loot.pickupItem and loot.pickupItem.resource_path == item_res_path:
					loot.position = pos
					loot.count += count
					loot.angular_velocity = randf_range(-10.0, 10.0)
					loot.linear_velocity = Vector2(loot.angular_velocity, randf_range(-60.0, -100.0))
					bucket.append(loot)
					if bucket.size() > LOOT_CACHE_PER_TYPE:
						bucket.pop_front()
					_recent_loot_by_path[item_res_path] = bucket
					return

	# Always spawn 1 stacked ItemPickup instead of 10-20 separate RigidBody2D nodes
	var instance = LootDropsManager.ITEM_PICKUP.instantiate()
	instance.position = pos
	instance.pickupItem = item_res
	instance.count = count
	instance.connect("play_pickup_sound", mgr.play_pickup_sound)
	instance.dropped_by_player = dropped_by_player
	mgr.loot_drops.add_child.call_deferred(instance)

	if not dropped_by_player:
		var bucket2: Array = _recent_loot_by_path.get(item_res_path, [])
		bucket2.append(instance)
		if bucket2.size() > LOOT_CACHE_PER_TYPE:
			bucket2.pop_front()
		_recent_loot_by_path[item_res_path] = bucket2

const MAX_BULLET_POOL: int = 96
const MAX_PREGEN_RAM_CHUNKS: int = 2048
const PREGEN_TASKS_PER_SCAN: int = 6

static var _bullet_recycle_idx: int = 0
static var _high_ram_mode: bool = false
static var _physical_ram_mb: int = 0
static var _pinned_resources: Array = []
static var _ram_warmed: bool = false

# Predictive multi-core RAM chunk cache (keyed by Vector2i chunk_id)
static var _pregen_mutex: Mutex = Mutex.new()
static var _pregen_cache: Dictionary = {}
static var _pregen_inflight: Dictionary = {}
static var _pregen_task_ids: Array[int] = []
static var _pregen_seed: int = -1
static var _pregen_level: int = -999
static var _pregen_shift_up: int = -1
static var _pregen_chunk_size: int = 16
static var _pregen_only_coal: bool = false
static var _pregen_only_clay: bool = false
static var _ram_cache_hits: int = 0
static var _ram_cache_misses: int = 0

static func init_high_ram_cache() -> void:
	if _ram_warmed:
		return
	_ram_warmed = true
	_ensure_tables()
	var mem: Dictionary = OS.get_memory_info()
	var phys_bytes: int = int(mem.get("physical", 0))
	_physical_ram_mb = int(phys_bytes / (1024 * 1024))
	_high_ram_mode = (_physical_ram_mb >= 12000 or _physical_ram_mb == 0)

	# Pin core hot scenes & resources permanently in RAM so disk/zip I/O never stalls mid-shift
	var core_paths: Array[String] = [
		"res://resources/Inventories/PlayerInventory.tres",
		"res://resources/Inventories/Stockpile.tres",
		"res://resources/unlockable_items/scripts/item_unlocks.tres",
		"res://scenes/tilemaps/tile_map_chunk.tscn",
		"res://scenes/ItemPickup2.tscn",
		"res://scenes/Bullet.tscn",
		"res://scenes/Spark.tscn"
	]
	for p in core_paths:
		if ResourceLoader.exists(p):
			var r = load(p)
			if r != null:
				_pinned_resources.append(r)

	# Pin all vanilla mineral/gem item resources into _item_res_cache
	var loot_dir := DirAccess.open("res://resources/Items/Minerals")
	if loot_dir:
		loot_dir.list_dir_begin()
		var fname: String = loot_dir.get_next()
		while fname != "":
			if not loot_dir.current_is_dir() and (fname.ends_with(".tres") or fname.ends_with(".res")):
				var full_p: String = "res://resources/Items/Minerals/" + fname
				var item_r = _get_cached_item(full_p)
				if item_r != null:
					_pinned_resources.append(item_r)
			fname = loot_dir.get_next()
		loot_dir.list_dir_end()

static func _reset_pregen_if_needed(tm: TileMapManager) -> void:
	var n_seed: int = int(tm.noise.seed) if tm.noise else 0
	var lvl_id: int = int(Gvars.level) if Gvars else 0
	var shift_up: int = int(Gvars.bonus_equipment_manager.shift_layers_up) if (Gvars and Gvars.bonus_equipment_manager) else 0
	var cs: int = int(tm.chunk_size)
	var only_coal: bool = false
	var only_clay: bool = false
	if Gvars and ("hard_modifier" in Gvars) and Gvars.hard_modifier:
		var md: Dictionary = Gvars.hard_modifier._hard_modifier_effect({"only_coal": false, "only_clay": false})
		only_coal = bool(md.get("only_coal", false))
		only_clay = bool(md.get("only_clay", false))

	if n_seed != _pregen_seed or lvl_id != _pregen_level or shift_up != _pregen_shift_up or cs != _pregen_chunk_size or only_coal != _pregen_only_coal or only_clay != _pregen_only_clay:
		_pregen_mutex.lock()
		_pregen_cache.clear()
		_pregen_inflight.clear()
		_pregen_seed = n_seed
		_pregen_level = lvl_id
		_pregen_shift_up = shift_up
		_pregen_chunk_size = cs
		_pregen_only_coal = only_coal
		_pregen_only_clay = only_clay
		_pregen_mutex.unlock()

static func _is_standard_predictive_level(lvl_id: int) -> bool:
	return lvl_id in [
		Gconsts.Level.STANDARD,
		Gconsts.Level.SPARSE,
		Gconsts.Level.FUNNEL,
		Gconsts.Level.TIGHT_FUNNEL,
		Gconsts.Level.SHALLOW,
		Gconsts.Level.STANDARD_TEST
	]

static func _compute_standard_lvl(lvl_id: int, x: int, y: int, shift_up: int, rng: RandomNumberGenerator) -> int:
	if y < 0:
		return -2
	var metric: float = float(y)
	if lvl_id == Gconsts.Level.FUNNEL:
		metric = float(abs(x - 14))
	elif lvl_id == Gconsts.Level.TIGHT_FUNNEL:
		metric = float(abs(x - 14)) * 2.0
	elif lvl_id == Gconsts.Level.SHALLOW:
		metric = float(y) * 2.5

	var w: float = cos(float(x) / 20.0 + rng.randf())
	var lvl: int = 19
	if metric + 5.0 * w < 10.0:
		lvl = 0
	elif metric + 6.0 * w < 30.0:
		lvl = 1
	elif metric + 6.0 * w < 35.0:
		lvl = 2
	elif metric + 6.0 * w < 40.0:
		lvl = 3
	elif metric + 6.0 * w < 65.0:
		lvl = 4
	elif metric + 6.0 * w < 70.0:
		lvl = 5
	elif metric + 6.0 * w < 80.0:
		lvl = 6
	elif metric + 6.0 * w < 110.0:
		lvl = 7
	elif metric + 6.0 * w < 115.0:
		lvl = 8
	elif metric + 6.0 * w < 120.0:
		lvl = 9
	elif metric + 6.0 * w < 135.0:
		lvl = 10
	elif metric + 6.0 * w < 300.0:
		lvl = 11
	elif metric + 6.0 * w < 450.0:
		lvl = 12
	elif metric + 6.0 * w < 600.0:
		lvl = 13
	elif metric + 6.0 * w < 750.0:
		lvl = 14
	elif metric + 6.0 * w < 900.0:
		lvl = 15
	elif metric + 6.0 * w < 1050.0:
		lvl = 16
	elif metric + 6.0 * w < 1200.0:
		lvl = 17
	elif metric + 6.0 * w < 1350.0:
		lvl = 18

	if shift_up > 0 and lvl >= 0:
		lvl = mini(19, lvl + shift_up)
	return lvl

static func schedule_predictive_pregen(tm: TileMapManager) -> void:
	if not _high_ram_mode or not is_instance_valid(tm) or not tm.noise:
		return
	_ensure_tables()
	_reset_pregen_if_needed(tm)
	if not _is_standard_predictive_level(_pregen_level):
		return
	if _pregen_cache.size() >= MAX_PREGEN_RAM_CHUNKS:
		return
	if not Game or not ("current_node" in Game) or not is_instance_valid(Game.current_node):
		return
	var player: Node = Game.current_node.get_node_or_null("Player")
	if not (player is Node2D):
		return

	var center: Vector2i = tm.get_chunk_id_pos((player as Node2D).global_position)
	var cs: int = _pregen_chunk_size
	var lvl_id: int = _pregen_level
	var shift_up: int = _pregen_shift_up
	var only_coal: bool = _pregen_only_coal
	var only_clay: bool = _pregen_only_clay
	var is_sparse: bool = (lvl_id == Gconsts.Level.SPARSE)
	var n_seed: int = _pregen_seed
	var n_freq: float = tm.noise.frequency
	var n_type: int = tm.noise.noise_type
	var n_fractal: int = tm.noise.fractal_type

	# Reap finished background WorkerThreadPool task handles to prevent leaks
	for ti in range(_pregen_task_ids.size() - 1, -1, -1):
		var tid: int = _pregen_task_ids[ti]
		if WorkerThreadPool.is_task_completed(tid):
			WorkerThreadPool.wait_for_task_completion(tid)
			_pregen_task_ids.remove_at(ti)

	var queued: int = 0
	# Bias downward (+y) since players dig & blast downward quickly
	for dy in range(0, 7):
		for dx in range(-4, 5):
			if queued >= PREGEN_TASKS_PER_SCAN:
				return
			var cid := Vector2i(center.x + dx, center.y + dy)
			if cid.y < 1:
				continue # Keep overground/surface chunks on main thread for grass/bedrock accuracy
			if tm.chunks_created.has(cid):
				continue
			_pregen_mutex.lock()
			var already: bool = _pregen_cache.has(cid) or _pregen_inflight.has(cid)
			if not already:
				_pregen_inflight[cid] = true
			_pregen_mutex.unlock()
			if already:
				continue

			queued += 1
			var worker := func() -> void:
				var local_noise := FastNoiseLite.new()
				local_noise.seed = n_seed
				local_noise.noise_type = n_type
				local_noise.frequency = n_freq
				local_noise.fractal_type = n_fractal

				var rng := RandomNumberGenerator.new()
				rng.seed = (cid.x * 73856093) ^ (cid.y * 19349663) ^ n_seed
				var total: int = cs * cs
				var out_tiles := PackedInt32Array()
				out_tiles.resize(total)
				var base_x: int = cid.x * cs
				var base_y: int = cid.y * cs

				for y in range(cs):
					var gy: int = base_y + y
					var gyf: float = float(gy)
					var row_off: int = y * cs
					for x in range(cs):
						var gx_i: int = base_x + x
						var lvl: int = _compute_standard_lvl(lvl_id, gx_i, gy, shift_up, rng)
						if only_clay and lvl >= 0:
							lvl = 1
						lvl = clampi(lvl, 0, 19)
						var enums: PackedInt32Array = _lvl_coal_enums[lvl] if only_coal else _lvl_tile_enums[lvl]
						var thresh: PackedFloat32Array = _lvl_thresholds[lvl]
						var nz: PackedFloat32Array = _lvl_noise_z[lvl]
						var chosen: int = 0
						var gxf: float = float(gx_i)
						var count: int = enums.size()
						for k in range(count):
							if thresh[k] > local_noise.get_noise_3d(gxf, gyf, nz[k]):
								if is_sparse:
									if rng.randf() < 0.5:
										chosen = enums[k]
								else:
									chosen = enums[k]
						out_tiles[row_off + x] = chosen

				_pregen_mutex.lock()
				_pregen_inflight.erase(cid)
				if n_seed == _pregen_seed and lvl_id == _pregen_level and _pregen_cache.size() < MAX_PREGEN_RAM_CHUNKS:
					_pregen_cache[cid] = out_tiles
				_pregen_mutex.unlock()

			var tid_new: int = WorkerThreadPool.add_task(worker, false, "CoalRamPregen")
			_pregen_task_ids.append(tid_new)

static func try_take_pregen_tiles(cid: Vector2i, expected_total: int) -> PackedInt32Array:
	_pregen_mutex.lock()
	var found: bool = _pregen_cache.has(cid)
	var data := PackedInt32Array()
	if found:
		data = _pregen_cache[cid]
		_pregen_cache.erase(cid)
	_pregen_mutex.unlock()
	if found and data.size() == expected_total:
		_ram_cache_hits += 1
		return data
	_ram_cache_misses += 1
	return PackedInt32Array()

static func get_telemetry_dict() -> Dictionary:
	_pregen_mutex.lock()
	var cached_n: int = _pregen_cache.size()
	var inflight_n: int = _pregen_inflight.size()
	_pregen_mutex.unlock()
	return {
		"high_ram": _high_ram_mode,
		"phys_ram_mb": _physical_ram_mb,
		"ram_used_mb": int(OS.get_static_memory_usage() / (1024 * 1024)),
		"pinned_res": _pinned_resources.size(),
		"pregen_cached": cached_n,
		"pregen_inflight": inflight_n,
		"cache_hits": _ram_cache_hits,
		"cache_misses": _ram_cache_misses,
		"mega_bombs": _mega_bombs.size()
	}

static func apply_tile_effects_fast(tm: TileMapManager) -> void:
	tm._tile_flashes = []
	for chunk in tm.chunks.get_children():
		if chunk is TileMapChunk:
			if chunk.state != TileMapChunk.States.DISABLED:
				if (not chunk.damage_tiles.is_empty()) or (not chunk.poison_tiles.is_empty()) or (not chunk.burn_tiles.is_empty()):
					chunk.apply_tile_effects()
	if is_instance_valid(tm.tile_flashes):
		tm.tile_flashes.flash_tiles(tm._tile_flashes)

static func shoot_bullets_pooled(player: Node2D, p_bullet_count: int, p_speed: float, p_damage: float, p_distance: float, p_bullet_spread: float) -> void:
	var tree: SceneTree = player.get_tree()
	if not tree:
		return
	var all_bullets: Array = tree.get_nodes_in_group("bullets")
	var pool_size: int = all_bullets.size()
	var count: int = clampi(p_bullet_count, 1, 16)
	var base_dir: Vector2 = player.ray_cast_tool.target_position
	if base_dir.length_squared() < 0.001:
		base_dir = (player.pointer_global_pos - player.global_position)
		if base_dir.length_squared() < 0.001:
			base_dir = Vector2(24.0, 0.0)
	var speed_adj: float = 0.0

	if pool_size > 0:
		var start_idx: int = player.bullet_idx % pool_size
		for i in range(pool_size):
			var idx: int = (start_idx + i) % pool_size
			var b = all_bullets[idx]
			if is_instance_valid(b) and (not b.is_live):
				b.tilemap = player.tilemap
				b.fired(
					player.global_position,
					base_dir + (p_bullet_spread * Vector2(randf() - 0.5, randf() - 0.5)),
					maxf(140.0, p_speed + speed_adj),
					p_damage,
					p_distance
				)
				speed_adj -= 5.0
				count -= 1
				if count <= 0:
					player.bullet_idx = (idx + 1) % pool_size
					return

	# Spawn new bullets only up to MAX_BULLET_POOL; beyond that, recycle oldest bullet
	while count > 0:
		if pool_size < MAX_BULLET_POOL:
			var instance = player.BULLET.instantiate()
			instance.tilemap = player.tilemap
			instance.fired(
				player.global_position,
				base_dir + (p_bullet_spread * Vector2(randf() - 0.5, randf() - 0.5)),
				maxf(140.0, p_speed + speed_adj),
				p_damage,
				p_distance
			)
			player.add_sibling.call_deferred(instance)
			pool_size += 1
		elif pool_size > 0:
			_bullet_recycle_idx = (_bullet_recycle_idx + 1) % pool_size
			var rb = all_bullets[_bullet_recycle_idx]
			if is_instance_valid(rb):
				rb.tilemap = player.tilemap
				rb.fired(
					player.global_position,
					base_dir + (p_bullet_spread * Vector2(randf() - 0.5, randf() - 0.5)),
					maxf(140.0, p_speed + speed_adj),
					p_damage,
					p_distance
				)
		speed_adj -= 5.0
		count -= 1
	player.bullet_idx = 0
