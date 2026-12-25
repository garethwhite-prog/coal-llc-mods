extends Node

const MAX_VISUAL_CAPS: Dictionary = {
	"conveyor": 14,
	"furnace": 8,
	"thumper": 8,
	"pylon": 6
}

var _tracked_mine: Node = null
var _rigs_root: Node2D = null
var _light_tex: GradientTexture2D = null
var _sweep_timer: float = 0.0
var _thump_timer: float = 0.0
var _anim_phase: float = 0.0
var _smelted_accum_cash: float = 0.0
var _smelted_rate_timer: float = 0.0

# Active rigs by type: Array of Dictionaries { node, pos, dir, badge, line, spr }
var _rigs: Dictionary = {
	"conveyor": [],
	"furnace": [],
	"thumper": [],
	"pylon": []
}

func _ready() -> void:
	name = "IndustrialAutomationController"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_light_tex()
	set_process(true)

func _build_light_tex() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.90, 0.65, 1.0),
		Color(1.0, 0.65, 0.25, 0.42),
		Color(0.0, 0.0, 0.0, 0.0)
	])
	_light_tex = GradientTexture2D.new()
	_light_tex.width = 192
	_light_tex.height = 192
	_light_tex.fill = GradientTexture2D.FILL_RADIAL
	_light_tex.fill_from = Vector2(0.5, 0.5)
	_light_tex.fill_to = Vector2(0.5, 0.0)
	_light_tex.gradient = grad

func _ensure_mine_root() -> bool:
	var cur: Node = Game.current_node if (Game and "current_node" in Game) else null
	if not is_instance_valid(cur) or not (cur is MineRegion):
		_tracked_mine = null
		_rigs_root = null
		return false
	if cur != _tracked_mine or not is_instance_valid(_rigs_root):
		_tracked_mine = cur
		_rigs = {"conveyor": [], "furnace": [], "thumper": [], "pylon": []}
		_rigs_root = Node2D.new()
		_rigs_root.name = "IndustrialAutomationRigs"
		_rigs_root.z_index = 8
		_tracked_mine.add_child(_rigs_root)
	return true

func deploy_rig(kind: String, pos: Vector2, owned_count: int, dir: int, tex: Texture2D) -> void:
	if not _ensure_mine_root():
		return
	var cap: int = int(MAX_VISUAL_CAPS.get(kind, 8))
	var max_allowed: int = mini(owned_count, cap)
	var list: Array = _rigs[kind]

	# Clean invalid entries
	for i in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[i]["node"]):
			list.remove_at(i)

	# Auto-aim conveyor toward nearest Blast Furnace or Quantum Pylon if one is within 260px horizontally!
	if kind == "conveyor":
		var best_dx: float = 999999.0
		for target_kind in ["furnace", "pylon"]:
			for tr in _rigs[target_kind]:
				if is_instance_valid(tr["node"]):
					var dpos: Vector2 = tr["pos"] - pos
					if absf(dpos.y) <= 56.0 and absf(dpos.x) < absf(best_dx) and absf(dpos.x) > 16.0:
						best_dx = dpos.x
		if absf(best_dx) < 320.0:
			dir = 1 if best_dx > 0.0 else -1

	var over_tiers: int = maxi(0, owned_count - cap)
	var over_mult: float = 1.0 + float(over_tiers) * 0.18

	# If already at visual cap, relocate oldest rig cleanly instead of spawning extra nodes!
	if list.size() >= max_allowed and list.size() > 0:
		var recycled: Dictionary = list.pop_front()
		if is_instance_valid(recycled["node"]):
			recycled["node"].queue_free()

	var root := Node2D.new()
	root.global_position = pos
	_rigs_root.add_child(root)

	var entry: Dictionary = {
		"node": root,
		"pos": pos,
		"dir": dir,
		"over_mult": over_mult,
		"owned": owned_count,
		"spr": null,
		"chevrons": null
	}

	if kind == "conveyor":
		# 10-tile (160px) glowing Mag-Lev Conveyor Belt track!
		var base_bar := Line2D.new()
		base_bar.width = 10.0
		base_bar.default_color = Color(0.10, 0.13, 0.20, 0.94)
		base_bar.add_point(Vector2(-80.0, 6.0))
		base_bar.add_point(Vector2(80.0, 6.0))
		root.add_child(base_bar)

		var rail := Line2D.new()
		rail.width = 3.0
		rail.default_color = Color(0.28, 0.88, 1.0, 0.92)
		rail.add_point(Vector2(-80.0, 2.0))
		rail.add_point(Vector2(80.0, 2.0))
		root.add_child(rail)

		var chev := Label.new()
		chev.text = ">>>   >>>   >>>   >>>" if dir > 0 else "<<<   <<<   <<<   <<<"
		chev.position = Vector2(-74.0, -7.0)
		chev.add_theme_font_size_override("font_size", 10)
		chev.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0, 0.95))
		root.add_child(chev)
		entry["chevrons"] = chev
	else:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if tex != null:
			var tw: float = 48.0 if kind == "furnace" else (46.0 if kind == "thumper" else 44.0)
			var sc: float = tw / maxf(16.0, float(tex.get_width()))
			spr.scale = Vector2(sc, sc)
		spr.position = Vector2(0.0, -8.0)
		root.add_child(spr)
		entry["spr"] = spr

		var pl := PointLight2D.new()
		pl.texture = _light_tex
		pl.blend_mode = Light2D.BLEND_MODE_ADD
		if kind == "furnace":
			pl.color = Color(1.0, 0.62, 0.22)
			pl.energy = 0.72
			pl.texture_scale = 1.35
		elif kind == "thumper":
			pl.color = Color(1.0, 0.82, 0.34)
			pl.energy = 0.45
			pl.texture_scale = 1.1
		else:
			pl.color = Color(0.42, 0.88, 1.0)
			pl.energy = 0.78
			pl.texture_scale = 1.45
		root.add_child(pl)

	if over_tiers > 0:
		var b := Label.new()
		b.text = "x%d OVERCLOCK" % (over_tiers + 1)
		b.position = Vector2(-34.0, -36.0)
		b.add_theme_font_size_override("font_size", 9)
		b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0))
		root.add_child(b)

	list.append(entry)
	# Refresh overclock multiplier across all placed instances of this kind
	for r_item in list:
		r_item["over_mult"] = over_mult

func _process(delta: float) -> void:
	if not _ensure_mine_root():
		return

	_anim_phase += delta * 6.0
	_smelted_rate_timer += delta
	if _smelted_rate_timer >= 1.0:
		if Gvars:
			Gvars.set_meta("industrial_cash_per_sec", _smelted_accum_cash / _smelted_rate_timer)
		_smelted_accum_cash = 0.0
		_smelted_rate_timer = 0.0

	# Subtle idle animation on Quantum Pylons & Conveyor chevrons
	for py in _rigs["pylon"]:
		if is_instance_valid(py["spr"]):
			(py["spr"] as Sprite2D).position.y = -8.0 + sin(_anim_phase * 0.8) * 3.0
	for cv in _rigs["conveyor"]:
		if is_instance_valid(cv["chevrons"]):
			var shift_x: float = fmod(_anim_phase * 9.0, 14.0) * float(cv["dir"])
			(cv["chevrons"] as Label).position.x = -74.0 + shift_x

	# 14 Hz batched Conveyor + Blast Furnace + Quantum Pylon sweep (O(1) spatial bounds, zero lag!)
	_sweep_timer += delta
	if _sweep_timer >= 0.072:
		_sweep_timer = 0.0
		_run_logistics_and_smelting_tick()

	# 1.1s Seismic Thumper rock-crushing cycle
	_thump_timer += delta
	if _thump_timer >= 1.10:
		_thump_timer = 0.0
		_run_seismic_thumpers()

func _run_logistics_and_smelting_tick() -> void:
	var has_conv: bool = not _rigs["conveyor"].is_empty()
	var has_furn: bool = not _rigs["furnace"].is_empty()
	var has_pyl: bool = not _rigs["pylon"].is_empty()
	if not has_conv and not has_furn and not has_pyl:
		return

	var player = _tracked_mine.get_node_or_null("Player")
	# Player Mag-Lev speed boost when running along an active Conveyor!
	if has_conv and is_instance_valid(player) and ("velocity" in player):
		var ppos: Vector2 = player.global_position
		for cv in _rigs["conveyor"]:
			if not is_instance_valid(cv["node"]):
				continue
			var cpos: Vector2 = cv["pos"]
			if absf(ppos.x - cpos.x) <= 86.0 and absf(ppos.y - cpos.y) <= 26.0:
				var bdir: float = float(cv["dir"])
				if player.velocity.x * bdir > 5.0:
					player.velocity.x = lerpf(player.velocity.x, bdir * 265.0 * float(cv["over_mult"]), 0.35)
				break

	var ldm = _tracked_mine.get_node_or_null("LootDropsManager")
	if not is_instance_valid(ldm):
		return
	var drops_node = ldm.get_node_or_null("LootDrops")
	if not is_instance_valid(drops_node):
		return

	var relic_furn_mult: float = 1.0
	if Gvars and Gvars.has_meta("relic_furnace_mult"):
		relic_furn_mult = float(Gvars.get_meta("relic_furnace_mult"))

	var stockpile_inv: Inventory = Gvars.stockpileInventory if (Gvars and "stockpileInventory" in Gvars) else null
	var furnace_cash_batch: Dictionary = {}
	var drops: Array = drops_node.get_children()

	for d in drops:
		if not is_instance_valid(d) or d.is_queued_for_deletion() or not ("pickupItem" in d) or d.pickupItem == null:
			continue
		var dpos: Vector2 = d.global_position
		var consumed: bool = false

		# 1. Blast Furnaces smelt nearby / conveyor-delivered ore for 2.25x cash + 100% Coal Quota credit!
		if has_furn:
			for f_idx in range(_rigs["furnace"].size()):
				var fn: Dictionary = _rigs["furnace"][f_idx]
				if not is_instance_valid(fn["node"]):
					continue
				var fpos: Vector2 = fn["pos"]
				var pull_r: float = 108.0 * minf(1.65, float(fn["over_mult"]))
				var dist_sq: float = dpos.distance_squared_to(fpos)
				if dist_sq <= 1156.0: # <= 34px: Smelt!
					var item: Item = d.pickupItem
					var cnt: float = float(d.count) if ("count" in d) else 1.0
					if item.itemID == "Coal" and stockpile_inv != null:
						stockpile_inv.addToInventory(item, cnt)
					var unit_val: float = maxf(2.0, float(item.itemSellPrice if ("itemSellPrice" in item and item.itemSellPrice > 0) else (10.0 if item.itemID == "Coal" else 25.0)))
					var payout: float = cnt * unit_val * 2.25 * float(fn["over_mult"]) * relic_furn_mult
					Gvars.CashCount += payout
					_smelted_accum_cash += payout
					if Gvars:
						var prev_sm: int = int(Gvars.get_meta("contract_smelted_count")) if Gvars.has_meta("contract_smelted_count") else 0
						Gvars.set_meta("contract_smelted_count", prev_sm + int(ceil(cnt)))
					furnace_cash_batch[f_idx] = float(furnace_cash_batch.get(f_idx, 0.0)) + payout
					d.queue_free()
					consumed = true
					break
				elif dist_sq <= pull_r * pull_r and d is RigidBody2D:
					var rb := d as RigidBody2D
					rb.sleeping = false
					rb.freeze = false
					var pull_dir: Vector2 = (fpos - dpos).normalized()
					rb.linear_velocity = rb.linear_velocity.lerp(pull_dir * 230.0, 0.48)

		if consumed:
			continue

		# 2. Quantum Pylons vacuum & teleport ore straight to Stockpile + 35% Purity Cash Bonus!
		if has_pyl:
			for py in _rigs["pylon"]:
				if not is_instance_valid(py["node"]):
					continue
				var ppos2: Vector2 = py["pos"]
				var pr: float = 156.0 * minf(1.6, float(py["over_mult"]))
				var dsq2: float = dpos.distance_squared_to(ppos2)
				if dsq2 <= 1600.0:
					var item2: Item = d.pickupItem
					var cnt2: float = float(d.count) if ("count" in d) else 1.0
					if stockpile_inv != null and item2.itemType in ["coal", "gem", "mineral"]:
						stockpile_inv.addToInventory(item2, cnt2)
					var bonus_cash: float = cnt2 * maxf(2.0, float(item2.itemSellPrice)) * 0.35 * float(py["over_mult"])
					Gvars.CashCount += bonus_cash
					_smelted_accum_cash += bonus_cash
					_spawn_pylon_zap(dpos, ppos2)
					d.queue_free()
					consumed = true
					break
				elif dsq2 <= pr * pr and d is RigidBody2D:
					var rb2 := d as RigidBody2D
					rb2.sleeping = false
					rb2.freeze = false
					rb2.linear_velocity = rb2.linear_velocity.lerp((ppos2 - dpos).normalized() * 290.0, 0.52)

		if consumed:
			continue

		# 3. Mag-Lev Conveyors propel ore rapidly down the line!
		if has_conv and d is RigidBody2D:
			for cv in _rigs["conveyor"]:
				if not is_instance_valid(cv["node"]):
					continue
				var cpos2: Vector2 = cv["pos"]
				if absf(dpos.x - cpos2.x) <= 86.0 and absf(dpos.y - cpos2.y) <= 28.0:
					var rb3 := d as RigidBody2D
					rb3.sleeping = false
					rb3.freeze = false
					var target_vx: float = float(cv["dir"]) * 225.0 * minf(2.2, float(cv["over_mult"]))
					rb3.linear_velocity.x = lerpf(rb3.linear_velocity.x, target_vx, 0.60)
					rb3.linear_velocity.y = minf(rb3.linear_velocity.y, -18.0)
					break

	# Spawn at most 1 coalesced floating "+g SMELTED" toast per active furnace batch (zero UI spam!)
	for f_key in furnace_cash_batch.keys():
		var idx_f: int = int(f_key)
		if idx_f < _rigs["furnace"].size() and is_instance_valid(_rigs["furnace"][idx_f]["node"]):
			_spawn_smelt_toast(_rigs["furnace"][idx_f]["pos"], float(furnace_cash_batch[f_key]))

func _run_seismic_thumpers() -> void:
	if _rigs["thumper"].is_empty():
		return
	var tilemap = _tracked_mine.get_node_or_null("TileMapManager")
	if not is_instance_valid(tilemap):
		return
	var player = _tracked_mine.get_node_or_null("Player")
	var base_pick: float = 30.0
	if is_instance_valid(player) and ("pickaxe_strength" in player) and float(player.pickaxe_strength) > 0.0:
		base_pick = float(player.pickaxe_strength)
	var day_num: int = maxi(1, int(Gvars.dayCount)) if (Gvars and "dayCount" in Gvars) else 1
	var day_scale: float = pow(1.38, float(mini(day_num - 1, 35)))

	# Relic Molten Overclock ALSO triggers thermal rock-cracking pulses around Blast Furnaces!
	var relic_thermal: bool = Gvars != null and Gvars.has_meta("relic_furnace_mult") and float(Gvars.get_meta("relic_furnace_mult")) > 1.2
	if relic_thermal:
		for fn in _rigs["furnace"]:
			if is_instance_valid(fn["node"]):
				_fracture_radius(tilemap, fn["pos"], 3, maxf(65.0, base_pick * 1.8 * day_scale), Color(1.0, 0.48, 0.18, 0.85))

	for th in _rigs["thumper"]:
		if not is_instance_valid(th["node"]):
			continue
		var tpos: Vector2 = th["pos"]
		var dmg: float = maxf(85.0, base_pick * 3.4 * day_scale * float(th["over_mult"]))
		_fracture_radius(tilemap, tpos, 4, dmg, Color(1.0, 0.84, 0.32, 0.90))
		if is_instance_valid(th["spr"]):
			var tw = (th["node"] as Node).create_tween()
			tw.tween_property(th["spr"], "position:y", -1.0, 0.07)
			tw.tween_property(th["spr"], "position:y", -8.0, 0.18)

func _fracture_radius(tilemap: Node, world_pos: Vector2, rad_tiles: int, dmg: float, ring_col: Color) -> void:
	var c_cell: Vector2i = tilemap.local_to_map(world_pos)
	for dx in range(-rad_tiles, rad_tiles + 1):
		for dy in range(-rad_tiles, rad_tiles + 1):
			if dx * dx + dy * dy <= rad_tiles * rad_tiles + 1:
				var cell := Vector2i(c_cell.x + dx, c_cell.y + dy)
				if tilemap.is_tile_breakable(cell):
					tilemap.damageTileCoords(cell, dmg)

	var ring := Line2D.new()
	ring.width = 2.8
	ring.default_color = ring_col
	for i in range(17):
		var a: float = float(i) * TAU / 16.0
		ring.add_point(world_pos + Vector2(cos(a), sin(a)) * float(rad_tiles * 15))
	_rigs_root.add_child(ring)
	var tw = _rigs_root.create_tween()
	tw.tween_property(ring, "modulate:a", 0.0, 0.24)
	tw.tween_callback(ring.queue_free)

func _spawn_smelt_toast(at_pos: Vector2, cash: float) -> void:
	var lbl := Label.new()
	lbl.text = "+%sg SMELTED" % _fmt_short(cash)
	lbl.global_position = at_pos + Vector2(-32.0, -34.0)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0))
	_rigs_root.add_child(lbl)
	var tw = _rigs_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 22.0, 0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.set_parallel(false)
	tw.tween_callback(lbl.queue_free)

func _spawn_pylon_zap(from_pos: Vector2, to_pos: Vector2) -> void:
	var zap := Line2D.new()
	zap.width = 2.2
	zap.default_color = Color(0.42, 0.94, 1.0, 0.92)
	zap.add_point(from_pos)
	zap.add_point((from_pos + to_pos) * 0.5 + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)))
	zap.add_point(to_pos)
	_rigs_root.add_child(zap)
	var tw = _rigs_root.create_tween()
	tw.tween_property(zap, "modulate:a", 0.0, 0.14)
	tw.tween_callback(zap.queue_free)

func _fmt_short(v: float) -> String:
	if v < 1000.0:
		return "%.0f" % v
	const S: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc"]
	var t: int = int(floor(log(v) / log(1000.0)))
	if t < S.size():
		return "%.1f%s" % [v / pow(1000.0, float(t)), S[t]]
	var exp10: int = int(floor(log(v) / log(10.0)))
	return "%.2fe+%d" % [v / pow(10.0, float(exp10)), exp10]
